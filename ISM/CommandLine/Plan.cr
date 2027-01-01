module ISM

  class CommandLine

    @preparedPlan : Array(Software::Information)?

    def installedTargets(names)
      names.uniq.map { |name| favouriteTarget(name) }
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def securityProviders(settings)
      entries = Core::Security::Resolution.requirements(settings: settings).map do |name|
        Software::Information::Parser.parseDependencyDescriptor(descriptor: Core::Security::Policy::Default::ImplementationPrefix + name)
      end

      @registry.expand(entries: entries)
    rescue failure
      ISM::Error.propagate(failure)
    end

    private def securityKernelRequirements(settings)
      plan = Core::Security::Resolution.dependencyPlan(settings: settings)

      names = plan.keys | plan.values.flatten | [Core::Security::Policy::Default::WorkspaceProvider]
      rules = Core::Security::Resolution.parse(data: settings.fallbackRules)

      unless rules.preference(name: Core::Security::Policy::Default::Source) == Core::Security::Policy::Default::PlainSource
        names << Core::Security::Policy::Default::SealedSource
      end

      policy = Core::Security::Policy::Default::Methods[Core::Security::Policy::Default::ElfInspection]
      providers = policy.flat_map { |method| Core::Security::Resolution.implementation(name: method).requirements }
      names |= providers & Core::Security::Resolution.requirements(settings: settings)

      if plan.values.any? { |attachments| !attachments.empty? }
        formats = Core::Security::Resolution.parse(data: settings.fallbackRules).imageFormats

        formats.each do |format|
          names << (format == Core::Security::Policy::Default::Squash ? Core::Security::Policy::Default::SquashMount : Core::Security::Policy::Default::ImageMount)
        end
      end

      names.flat_map do |name|
        key = Core::Security::Policy::Default::ImplementationPrefix + name
        fields = @registry.definitions[key]? || raise ArgumentError.new(Core::Security::Policy::Default::MissingDefinition % key)

        fields[Core::Security::Policy::Default::KernelField]? || raise ArgumentError.new(Core::Security::Policy::Default::MissingDefinition % key)
      end.uniq
    rescue failure
      ISM::Error.propagate(failure)
    end

    private def showSecurityProviders(settings)
      providers = securityProviders(settings: settings)
      symbols = securityKernelRequirements(settings: settings)

      unless symbols.empty?
        Core::Display.heading(text: Core::Security::Policy::Default::KernelTitle)

        Core::Security::Resolution.dependencyPlan(settings: settings).each do |method, choices|
          Core::Interface.paragraph(text: ([method] + choices).join(" → "))

          if method == Core::Security::Policy::Default::Fuse
            Core::Interface.paragraph(text: Core::Security::Policy::Default::FuseNote)
          elsif method == Core::Security::Policy::Default::FsFiles
            Core::Interface.paragraph(text: Core::Security::Policy::Default::ReducedFiles)
          end
        end

        if Core::Security::Resolution.dependencyPlan(settings: settings).values.any? { |choices| !choices.empty? }
          formats = Core::Security::Resolution.parse(data: settings.fallbackRules).imageFormats

          Core::Interface.paragraph(text: ([Core::Security::Policy::Default::FormatTools] + formats).join(" → "))
          Core::Interface.paragraph(text: Core::Security::Policy::Default::FormatInfo)
        end

        Core::Interface.paragraph(text: symbols.join(" "))
      end

      unless providers.empty?
        Core::Display.heading(text: Core::Security::Policy::Default::SecurityTools)

        providers.map(&.fullName).uniq.each do |name|
          puts "    #{name.colorize(Core::Colour::Default::Purple)}"
        end
      end
    rescue failure
      ISM::Error.propagate(failure)
    end

    def showPlan
      loadSoftwareDatabase

      changed = environmentRebuilds
      target = TargetRegistry.root
      fields = pendingSettings(target: target)

      if fields
        showTargetSummary(target: target, fields: fields)
      else
        securitySummary
      end

      showSecurityProviders(settings: fields ? readDraft(fields: fields) : @hostSettings.targetSettings)
      @registry.showPlan(requests: @favouriteGroups.flat_map(&.softwares).uniq, changedBuilds: changed.size, summary: !!fields, pendingTarget: !!fields)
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
        requirements = item.dependencies(includeInstalled: true)

        unless item.installedRecord
          requirements.concat(item.buildDependencies)
        end

        requirements.each do |dep|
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
        action = Component::Registry::Default::Disables

        if values.includes?(provider)
          action = Component::Registry::Default::Enables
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

    private def environmentRebuilds
      base = baseBuildEnvironment

      completedInstalledSoftwares.select do |item|
        !item.passEnabled && !item.buildEnvironmentDigest.empty? &&
          buildDigest(software: item, fingerprint: item.providerFingerprint, base: base) != item.buildEnvironmentDigest
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def resolvePlan(update : Bool, targetReview = nil)
      if prepared = @preparedPlan
        verifyPreparedPlan

        @preparedPlan = nil

        installResolvedPlan(plan: prepared, changes: @registry.changes)
        return
      end

      beginSecurityPlanning
      installed = completedInstalledSoftwares.reject(&.passEnabled).group_by(&.fullName)

      selectedSettings = @hostSettings.targetSettings

      showSecurityProviders(settings: selectedSettings)

      roots = (@registry.collect + securityProviders(settings: selectedSettings)).map do |dep|
        if !update && (existing = installed[dep.fullName]?)
          matches = Software::DependencyGraph.matches(AvailableSoftware.new(dep.port, dep.name, existing), dep.versionDescriptor)

          if compatible = matches.reject { |item| blocked?(item) }.max_by? { |item| item.versionRank }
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
      # Compare the resolved environment against the last completed build.
      environmentRebuilds.each do |item|
        unless @catalogueIndex.has_key?(item.fullName.downcase)
          raise ArgumentError.new(Core::Environment::Default::Invalid % item.fullVersionName)
        end

        candidate = getSoftwareInformation(item.fullVersionName)

        unless candidate.isValid
          raise ArgumentError.new(Core::Environment::Default::Invalid % item.fullVersionName)
        end
        @requestedSoftwares << candidate
      end
      @requestedSoftwares.uniq!(&.hiddenName)

      if update
        @requestedSoftwares = (getSoftwaresToUpdate + @requestedSoftwares).uniq(&.hiddenName)
      end
      planVersionChanges(automatic: update)
      plan = [] of Software::Information
      statuses = [] of Symbol

      unless @requestedSoftwares.empty?
        plan = getNeededSoftwares
      end
      cleanCalculationAnimation
      unless plan.empty?
        Core::Notification.calculationDone
        validateVersionChanges(plan)
        verifyTaskCleanup(plan)
        approveSecurityPlan(plan)

        statuses = getInstallationSoftwareStatuses(softwares: plan)

        Core::Notification.softwareList(neededSoftwares: plan, installationStatuses: statuses)
      end

      unless targetReview || @resolutionDraft
        securitySummary
      end

      if targetReview
        showTargetReview(review: targetReview)
      end

      @registry.showPlan(requests: @favouriteGroups.flat_map(&.softwares).uniq, resolving: true)

      unless plan.empty?
        analyseInstallers(plan: plan, visible: true)
        collectSources(plan: plan)
      end

      if @planningRoot
        @preparedPlan = plan
        @preparedSelections = reviewedSelections
        @preparedCatalogue = catalogueGeneration

        return
      end

      if plan.empty?
        Core::Notification.printQuestion(Component::Registry::Default::Question, highlight: true)
      else
        Core::Notification.planQuestion(statuses, Core::Notification::Default::InstallQuestion, structural: true)
      end

      unless getUserAgreement
        return
      end

      installResolvedPlan(plan: plan, changes: changes)
    rescue failure
      ISM::Error.propagate(failure)
    end

    private def installResolvedPlan(plan, changes)
      if fields = @resolutionDraft
        applyDraft(target: TargetRegistry.root, fields: fields)
      end

      changes.each do |key, values|
        unless @registry.definitions[key]["TYPE"]? == ["Kernel"]
          next
        end

        if id = values.first?
          if Ism.installedSoftwares.any? { |s| s.fullName == id && s.isKernelSources }
            selectKernelSources(name: id)
          else
            File.delete?(KernelSettings.path)
          end
        else
          File.delete?(KernelSettings.path)
        end
      end

      if plan.empty?
        if @hostSettings.autoBuildKernel && kernelIsSelected
          rebuildKernelForInstalledRequirements
        end
      else
        startInstallationProcess(neededSoftwares: plan)
        loadSystemInformationFile
        @installedSoftwares.clear
        loadInstalledSoftwareDatabase
      end
      refreshEnvironment
      @registry.applyPlan
      puts Component::Registry::Default::Completed.colorize(:green)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
