module ISM
  module Component
    alias Fields = Hash(String, Array(String))

    def self.descriptor(root, expected, kind)
      path = File.join(root, Filename::Information)
      data = Fields.new
      key = ""
      allowed = %w(NAME DESCRIPTION)

      if kind == "Port"
        allowed.concat(%w(TYPE CATALOGUE))
      elsif kind == "Implementation"
        allowed << Core::Security::Policy::Default::KernelField
      elsif kind == "Catalogue"
        allowed.concat(%w(CATEGORY ARGUMENTS EXAMPLES RELATED REFERENCES))
      end
      if kind == "Component"
        allowed << Registry::Default::InitialField
          allowed.concat(%w(TYPE MINIMUM MAXIMUM DEFAULT HIDDEN CRITICAL REBOOT DEPENDENCIES SELECTION FILES VALUES PROVIDEDENVIRONMENT))
      end
      PatchInformation.readRegular(path: path).each_line do |line|
        if line.blank?
          next
        end
        if line.starts_with?("    ") && !key.empty?
          unless (kind == "Catalogue" && %w(ARGUMENTS EXAMPLES RELATED REFERENCES).includes?(key)) || key == Registry::Default::InitialField || %w(DEPENDENCIES FILES VALUES PROVIDEDENVIRONMENT KERNELDEPENDENCIES).includes?(key) || data[key].empty?
            raise ArgumentError.new("Repeated #{key} in #{path}")
          end
          data[key] << line.strip
        else
          if !allowed.includes?(line) || data.has_key?(line)
            raise ArgumentError.new("Invalid field #{line} in #{path}")
          end

          key = line
          data[key] = [] of String
        end
      end
      unless data["NAME"]? == [expected] && expected.matches?(/\A[\w-]+\z/) && data.has_key?("DESCRIPTION") && data.values.none?(&.empty?)
        raise ArgumentError.new("Invalid #{kind} identity or description in #{path}")
      end
      if kind == "Port"
        if (data["TYPE"]? == ["Catalogue"]) != data.has_key?("CATALOGUE") || data["CATALOGUE"]?.try { |items| !items.first.matches?(/\A[A-Za-z][A-Za-z0-9]*\z/) }
          raise ArgumentError.new("Invalid catalogue in #{path}")
        end

        unless %w(Software Component Implementation Catalogue).includes?(data["TYPE"].first)
          raise ArgumentError.new("Invalid port type in #{path}")
        end
      elsif kind == "Component"
        min = data["MINIMUM"].first.to_i
        max = data["MAXIMUM"].first

        if min < 0 || (max != "unlimited" && max.to_i < Math.max(1, min))
          raise ArgumentError.new("Invalid limits in #{path}")
        end
        {"DEFAULT" => %w(true false), "HIDDEN" => %w(true false), "CRITICAL" => %w(true false), "REBOOT" => %w(required recommended), "SELECTION" => %w(manual automatic), "TYPE" => %w(C-Library Kernel Bootloader Architecture Language Timezone FileSystem)}.each do |k, choices|
          if data.has_key?(k) && !choices.includes?(data[k].first)
            raise ArgumentError.new("Invalid #{k} in #{path}")
          end
        end

        if data["DEFAULT"]? == ["true"] && (max == "1" || data["SELECTION"]? == ["automatic"])
          raise ArgumentError.new("Invalid default policy in #{path}")
        end

        if defaults = data[Registry::Default::InitialField]?
          if defaults.uniq(&.downcase).size != defaults.size || (max != "unlimited" && defaults.size > max.to_i) ||
             data["HIDDEN"]? == ["true"] || data["SELECTION"]? == ["automatic"] ||
             defaults.any? { |value| !value.matches?(Registry::Default::InitialPattern) }
            raise ArgumentError.new(Registry::Default::InvalidInitial % path)
          end
        end

        role = data["TYPE"]?.try(&.first) || ""
        lines = data["PROVIDEDENVIRONMENT"]? || [] of String
        actual = Core::Environment.bindings(role, lines)

        if expectedBindings = Core::Environment::Default::Rules[role]?
          unless actual == expectedBindings
            raise ArgumentError.new("Missing required environment declarations in #{path}")
          end
        end
        if %w(Architecture Language Timezone FileSystem).includes?(role)
          unless role == expected
            raise ArgumentError.new("Invalid component role #{role}")
          end
        end

        files = data["FILES"]? || [] of String

        unless files == Managed.files(role)
          raise ArgumentError.new("Invalid file authority for #{expected}")
        end
        data["DEPENDENCIES"]?.try &.each do |entry|
          unless Software::Information::Parser::DependencyVersionWithOptionsFilter.matches?(entry) || Software::Information::Parser::AbstractReference.matches?(entry)
            raise ArgumentError.new("Invalid dependency in #{path}")
          end
        end
      end
      if entries = data[Core::Security::Policy::Default::KernelField]?
        entries.each { |symbol| KernelConfiguration.symbolName(symbol: symbol) }
      end

      if kind == "Catalogue" && data.values.flatten.any? { |text| text.matches?(/[\p{Cc}\p{Cf}]/) }
        raise ArgumentError.new("Unsafe catalogue text in #{path}")
      end

      data
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

  end
end
