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

    def showPlan(requests, changedBuilds = 0)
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
          name = readable(key,item)
          suffix = ""

          if key == Keys::Language && index == 0 && !values.empty?
            suffix = Default::DefaultLabel
          elsif key == Keys::Architecture
            suffix = Default::AbiLabel
          end

          column = String.new

          if index == 0
            column = label
          end
          print "    ", column.ljust(22).colorize(Core::Colour::Default::Purple)
          if !values.includes?(item)
            puts "- #{name}".colorize(:red).to_s + suffix.colorize(Paint::Amber).to_s
          elsif !old.includes?(item) || (key == Component::Managed::Default::Language && index == 0 && old.first? != item)
            puts "+ #{name}".colorize(:green).to_s + suffix.colorize(Paint::Amber).to_s
          else
            puts "  #{name}".colorize(:white).to_s + suffix.colorize(Paint::Amber).to_s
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
      if changedBuilds > 0
        puts (Core::Environment::Default::Pending % changedBuilds).colorize(Paint::Amber)
      end

      pending = !changes.empty? || changedBuilds > 0
      missing = @definitions.keys.select { |k| k.starts_with?(Component::Registry::Default::ComponentPrefix) && choices(k).size < @definitions[k]["MINIMUM"].first.to_i }
      planStatus(pending,missing)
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
