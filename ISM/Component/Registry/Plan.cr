module ISM

  class Component::Registry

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
      File.join(File.realpath(Ism.hostSettings.targetPath), Path::AppliedFile)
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

    def showPlan(requests, changedBuilds = 0, summary = false, pendingTarget = false, resolving = false)
      before = @definitions.empty? ? Hash(String, Array(String)).new : applied
      visible = @definitions.keys.select { |key| key.starts_with?(Default::ComponentPrefix) && !hidden?(key: key) }.sort
      missing = [] of String
      pending = pendingTarget || changedBuilds > 0
      heading = summary

      unless summary
        puts Default::Title.colorize(Paint::Green)
        puts
      end

      visible.each do |key|
        values = choices(key: key)

        if values.size < @definitions[key]["MINIMUM"].first.to_i
          missing << key
        end

        old = before[key]? || [] of String

        if values.empty? && old.empty?
          next
        end

        if heading
          Core::Display.heading(text: Default::PlanComponents)
          heading = false
        end

        pending ||= values != old
        label = key.lchop(Default::ComponentPrefix)

        (values | old).each_with_index do |item, index|
          name = Core::Display.safe(text: readable(key: key, id: item))
          suffix = ""

          if supportsDefault?(key: key) && index == 0 && !values.empty?
            suffix = Default::DefaultLabel
          elsif key == Keys::Architecture
            suffix = Default::AbiLabel
          end

          column = String.new

          if index == 0
            column = label
          end

          labelText = column.colorize(Paint::Purple).to_s

          if !values.includes?(item)
            value = "- #{name}".colorize(:red).to_s
          elsif !old.includes?(item) || (supportsDefault?(key: key) && index == 0 && old.first? != item)
            value = "+ #{name}".colorize(Paint::Green).to_s
          else
            value = "  #{name}".colorize(Paint::White).to_s
          end

          View.field(label: labelText, value: value + suffix.colorize(Paint::Amber).to_s, span: Default::PlanWidth)
        end
      end

      unless requests.empty?
        puts Component::Registry::Default::Requests.colorize(:green)
        requests.sort.each do |id|
          port, _, name = id.partition(':')
          puts "    #{port.colorize(:red)}:#{name.colorize(:green)}"
        end
      end
      if changedBuilds > 0
        puts (Core::Environment::Default::Pending % changedBuilds).colorize(Paint::Amber)
      end

      unless @definitions.empty? || Ism.planningRoot
        pending ||= !changes.empty?
      end

      planStatus(pending: pending, missing: missing, span: Default::PlanWidth, resolving: resolving)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def applyPlan
      previous = applied
      root = File.realpath(Ism.hostSettings.targetPath)
      validateValues
      Managed::Default::Supported.each do |key, path|
        unless @values.has_key?(key)
          next
        end
        if owner = Ism.installedSoftwares.find { |s| s.installedFiles.any? { |f| f.path == path } }
          raise ArgumentError.new(Core::Interface.conflict(path, owner.fullVersionName, key))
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
end
