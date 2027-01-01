module ISM
  class Software
    class Information
      def field(key)
        @resources[key]?.try(&.first?.try(&.strip))
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def declarations(section)
        values = Hash(String, Hash(String, String)).new
        current = ""

        @resources[section]?.try &.each do |line|
          match = /^    (name|version|localVersion|embedConfig|linker): ([\w.-]+)$/.match(line) || raise ArgumentError.new("Invalid #{section} for #{fullName}")
          key, value = match[1], match[2]

          if key == "name"
            current = value

            if values.has_key?(current)
              raise ArgumentError.new("Duplicate #{current}")
            end

            values[current] = Hash(String, String).new
          else
            if current.empty? || values[current].has_key?(key)
              raise ArgumentError.new("Invalid #{key} for #{current}")
            end
            if key == BuildRequirements::Default::Driver
              unless section == BuildRequirements::Default::Providers && current == BuildRequirements::Default::Component && BuildRequirements::Default::Drivers.has_key?(value)
                raise ArgumentError.new(BuildRequirements::Default::InvalidProvider % fullName)
              end
            elsif key == Core::KernelReader::Default::Embedding
              unless section == "COMPONENTS" && current == "Kernel" && value.in?("true", "false")
                raise ArgumentError.new("Invalid kernel configuration embedding preference")
              end
            elsif key == "localVersion"
              unless section == "COMPONENTS" && value.matches?(/\A-[\w.-]+\z/)
                raise ArgumentError.new("Invalid kernel suffix")
              end
            else
              SemanticVersion.parse(value)
            end

            values[current][key] = value
          end
        end
        values
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def validateDeclarations
        Configuration::Lifecycle.declared(software: self)
        BuildRequirements.parse(software: self)
        LocalTools.validate(@resources)
        Integrity.declarations(consumer: self)
        Publication.validate(software: self)

        if gen = @resources["LOCALEGENERATOR"]?
          unless gen == ["    localedef"] && declarations("COMPONENTS").has_key?("C-Library")
            raise ArgumentError.new("Invalid locale generator")
          end
        end
        Stripping.new(@resources["STRIPPING"]?)
        provider = declarations(section: BuildRequirements::Default::Providers)[BuildRequirements::Default::Component]?

        if provider && !provider.has_key?(BuildRequirements::Default::Driver)
          raise ArgumentError.new(BuildRequirements::Default::InvalidProvider % fullName)
        end

        declarations("PROVIDES")
        declarations(section: Storage::Default::Section).each do |name, fields|
          valid = name.starts_with?(Storage::Default::FS) && Storage::Default::FileSystems.has_key?(name.lchop(Storage::Default::FS))

          unless fields.empty? && (valid || {Storage::Default::Lvm, Storage::Default::Encryption}.includes?(name))
            raise ArgumentError.new("Invalid storage capability for #{fullName}")
          end
        end
        {"COLLECTCOMPONENTS" => /\Atrue\z/, "PORTCOMMIT" => /\A([a-f0-9]{40}|[a-f0-9]{64})\z/}.each do |key, pattern|
          unless lines = @resources[key]?
            next
          end
          unless lines.size == 1 && lines.first.strip.matches?(pattern)
            raise ArgumentError.new("Invalid #{key} for #{fullName}")
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def slot
        history.slot(version)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def history
        Versions.current(port, name)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def versionFamily
        history.family(version)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def versionRank
        history.rank(version)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end
  end
end
