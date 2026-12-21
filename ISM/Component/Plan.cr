module ISM
  class Component::Registry
    module Default
      ComponentPrefix = "Component:"
      Invalid         = "Invalid applied component record"
      Title           = "\n  System configuration"
      DefaultLabel    = " (default)"
      AbiLabel        = " (64Bits)"
      Requests        = "\n  Requested software\n"
      Pending         = "Pending changes"
      Current         = "Up to date"
      Missing         = "Missing selections"
      Required        = "System plan requires resolution"
      Action          = "Run ism plan resolve before retrying."
      NoRoots         = "Open the component port and select the required components."
      Question        = "Apply the selected system configuration?"
      Completed       = "\n  System configuration applied\n"
      Compare         = "Comparing selected and applied components"
      Calculation     = "System plan: "
      Instruction     = "\n    Run ism plan resolve to apply the changes."
      Activates       = "activates"
      Deactivates     = "deactivates"
      KeyPattern      = /\AComponent:[\w-]+\z/
    end

    def desired
      result = Hash(String, Array(String)).new

      @definitions.keys.sort.each do |key|
        unless key.starts_with?(Component::Registry::Default::ComponentPrefix)
          next
        end
        result[key] = choices(key).dup
      end
      result
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def planPath
      File.join(File.realpath(Ism.settings.rootPath), Path::AppliedFile)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def applied
      result = Hash(String, Array(String)).new

      if File.exists?(planPath)
        PatchInformation.readRegular(planPath).each_line do |line|
          key, _, values = line.partition('=')

          unless key.matches?(Component::Registry::Default::KeyPattern) && !result.has_key?(key)
            raise ArgumentError.new(Component::Registry::Default::Invalid)
          end
          result[key] = values.split(',', remove_empty: true)
        end
      end
      result
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def changes
      old = applied
      current = desired
      removed = old.keys - current.keys

      if missing = removed.find { |key| !old[key].empty? }
        raise ArgumentError.new("Restore the port defining #{missing} before changing the system plan.")
      end
      current.reject { |key, values| (old[key]? || [] of String) == values }
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def showPlan(requests)
      before = applied
      puts Component::Registry::Default::Title.colorize(Core::Colour::Default::Green)
      puts
      desired.each do |key, values|
        old = before[key]? || [] of String

        if values.empty? && old.empty?
          next
        end
        label = key.lchop(Component::Registry::Default::ComponentPrefix)
        (values | old).each_with_index do |item, index|
          name = item.split(':').last

          if key == Component::Managed::Default::Language && index == 0 && !values.empty?
            name += Component::Registry::Default::DefaultLabel
          end
          if key == Component::Managed::Default::Architecture
            name += Component::Registry::Default::AbiLabel
          end
          column = String.new

          if index == 0
            column = label
          end
          print "    ", column.ljust(22).colorize(Core::Colour::Default::Purple)
          if !values.includes?(item)
            puts "- #{name}".colorize(:red)
          elsif !old.includes?(item) || (key == Component::Managed::Default::Language && index == 0 && old.first? != item)
            puts "+ #{name}".colorize(:green)
          else
            puts "  #{name}".colorize(:white)
          end
        end
      end
      unless requests.empty?
        puts Component::Registry::Default::Requests.colorize(:green)
        requests.sort.each do |id|
          port, _, name = id.partition(':')
          puts "    #{port.colorize(:red)}:#{name.colorize(:green)}"
        end
      end
      pending = !changes.empty?
      missing = @definitions.keys.select { |k| k.starts_with?(Component::Registry::Default::ComponentPrefix) && choices(k).size < @definitions[k]["MINIMUM"].first.to_i }
      status = Component::Registry::Default::Current
      colour = :green

      if !missing.empty?
        status = Component::Registry::Default::Missing
        colour = :yellow
      elsif pending
        status = Component::Registry::Default::Pending
        colour = :yellow
      end
      puts "\n    Status                  #{status.colorize(colour)}"
      if !missing.empty?
        puts "\n    Configure #{missing.join(", ")} before resolving the plan."
      elsif pending
        puts Component::Registry::Default::Instruction
      end
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def applyPlan
      previous = applied
      root = File.realpath(Ism.settings.rootPath)
      validateValues
      Managed::Default::Supported.each do |key, path|
        unless @values.has_key?(key)
          next
        end
        if owner = Ism.installedSoftwares.find { |s| s.installedFiles.any? { |f| f.path == path } }
          raise ArgumentError.new("#{path} is already owned by #{owner.fullVersionName}. Review ownership before applying #{key}.")
        end
      end
      begin
        if Ism.targetSystemInformation.handleChroot
          Core::Security.unlockSystemAccess(Ism)
        end
        Core::Security.runAsSuperUser(propagate: true) { applyValues(root, previous) }
      ensure
        if Ism.targetSystemInformation.handleChroot
          Core::Security.lockSystemAccess(Ism)
        end
      end
      Managed.atomic(planPath, desired.map { |k, v| "#{k}=#{v.join(',')}\n" }.join)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end

  class CommandLine
    def installedTargets(names)
      names.uniq.map { |name| favouriteTarget(name, true).not_nil! }
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def showPlan
      startCalculationAnimation(Component::Registry::Default::Calculation, Component::Registry::Default::Compare)
      loadSoftwareDatabase
      playCalculationAnimation(Component::Registry::Default::Compare)
      cleanCalculationAnimation
      Core::Notification.calculationDone
      @registry.showPlan(@favouriteGroups.flat_map(&.softwares).uniq)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def checkStructuralChanges(plan)
      @registry.validateValues
      pending = @registry.changes

      if pending.empty?
        return
      end
      previous = @registry.applied
      links = Hash(String, String).new
      visited = Set(String).new
      queue = (@requestedSoftwares + plan).dup
      inventory = completedInstalledSoftwares.group_by(&.fullName)

      until queue.empty?
        item = queue.pop

        unless visited.add?(item.hiddenName)
          next
        end
        links[item.fullName] ||= item.fullName

        item.options.select(&.active).each do |option|
          option.conditions.try &.each_value do |chain|
            chain.each { |condition| condition.checkPending(pending, previous, links, item.fullName) }
          end
        end
        item.conditions.try &.each_value do |chain|
          chain.each { |condition| condition.checkPending(pending, previous, links, item.fullName) }
        end
        item.dependencies(includeInstalled: true).each do |dep|
          if !links.has_key?(dep.fullName) || links[dep.fullName] == dep.fullName
            links[dep.fullName] = item.fullName
          end
          inventory[dep.fullName]?.try { |installed| queue.concat(installed) }
        end
      end
      pending.each do |key, values|
        old = previous[key]? || [] of String
        touched = (values - old) + (old - values)
        provider = touched.find { |id| links.has_key?(id) }

        unless provider
          next
        end
        item = (plan + completedInstalledSoftwares).find { |s| s.fullName == provider }
        requirements = item.try(&.kernelDependencies).try(&.join(", ")) || ""
        action = Component::Registry::Default::Deactivates

        if values.includes?(provider)
          action = Component::Registry::Default::Activates
        end
        cause = "#{key} #{action} #{provider}"
        cause += "\n    Requested by    #{links[provider]}"
        unless requirements.empty?
          cause += "\n    Kernel          #{requirements}"
        end
        Core::Notification.error(cause, nil, title: Component::Registry::Default::Required, action: Component::Registry::Default::Action)
        exitProgram(code: Core::ExitCode::DependencyResolutionFailure)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def resolvePlan(update : Bool)
      beginSecurityPlanning
      installed = completedInstalledSoftwares.reject(&.passEnabled).group_by(&.fullName)

      roots = @registry.collect.map do |dep|
        if !update && (existing = installed[dep.fullName]?)
          matches = Software::DependencyGraph.matches(AvailableSoftware.new(dep.port, dep.name, existing), dep.versionDescriptor)

          if compatible = matches.reject { |item| blocked?(item) }.max_by? { |item| SemanticVersion.parse(item.version) }
            dep.providerVersion = compatible.version
          end
        end
        software = dep.information

        unless software.isValid
          raise ArgumentError.new("Missing component requirement #{dep.fullName} #{dep.versionDescriptor}")
        end
        software
      end
      if roots.empty?
        raise ArgumentError.new(Component::Registry::Default::NoRoots)
      end
      @requestedSoftwares = roots.uniq(&.hiddenName).reject { |s| sameInstalledSoftwareSelection?(s) }
      old = @registry.applied
      changes = @registry.changes

      if !changes.empty? && !old.empty?
        touched = changes.flat_map { |k, v| v | (old[k]? || [] of String) }.to_set

        completedInstalledSoftwares.reject(&.passEnabled).each do |item|
          unless @catalogueIndex.has_key?(item.fullName.downcase)
            next
          end
          candidate = getSoftwareInformation(item.fullVersionName)

          unless candidate.isValid
            next
          end
          previous = item.installedChoiceDependencies.map(&.fullName).to_set
          current = candidate.dependencies(includeInstalled: true).map(&.fullName).to_set

          if !(previous & touched).empty? || !(current & touched).empty?
            if (previous & touched) != (current & touched)
              @requestedSoftwares << candidate
            end
          end
        end
        @requestedSoftwares.uniq!(&.hiddenName)
      end
      if update
        @requestedSoftwares = (getSoftwaresToUpdate + @requestedSoftwares).uniq(&.hiddenName)
      end
      planVersionChanges(automatic: update)
      plan = [] of Software::Information

      unless @requestedSoftwares.empty?
        plan = getNeededSoftwares
      end
      cleanCalculationAnimation
      unless plan.empty?
        Core::Notification.calculationDone
        validateVersionChanges(plan)
        verifyTaskCleanup(plan)
        approveSecurityPlan(plan)
        Core::Notification.softwareList(neededSoftwares: plan, installationStatuses: getInstallationSoftwareStatuses(plan))
      end
      @registry.showPlan(@favouriteGroups.flat_map(&.softwares).uniq)
      if plan.empty?
        Core::Notification.printQuestion(Component::Registry::Default::Question, highlight: true)
      else
        Core::Notification.installationQuestion(plan.size)
      end
      unless getUserAgreement
        return
      end
      if plan.empty?
        if @settings.autoBuildKernel && kernelIsSelected
          rebuildKernelForInstalledRequirements
        end
      else
        startInstallationProcess(plan)
        loadSystemInformationFile
        @installedSoftwares.clear
        loadInstalledSoftwareDatabase
      end
      @registry.applyPlan
      puts Component::Registry::Default::Completed.colorize(:green)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
