module ISM
    class Software
        @[ISM::Core::Data::JoinedFields]
        class Settings

            include ISM::Core::Data::Exportable
            include SelectionSettings

            getter excludedDependencies = Array(String).new
            getter additionalDependencies = Array(String).new
            property blocked = false
            getter environment = Array(EnvironmentVariable).new

            # An empty version names the parent scope, which also applies to future releases.
            def self.path(root : String, port : String, name : String, version : String = "") : String
                return File.join(root, Path::SettingsSoftwaresDirectory, port, name, version, Filename::SoftwareSettings)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.load(path : String) : Settings
                if !File.exists?(path)
                    return new
                end

                document = Core::Data.parse(content: File.read(path), source: path)
                document.validateSections("EXCLUDEDDEPENDENCIES", "ADDITIONALDEPENDENCIES", "BLOCKED", "ENVIRONMENT", "ENABLEDOPTIONS", "DISABLEDOPTIONS", "SELECTEDDEPENDENCIES")
                settings = fromData(document)

                settings.excludedDependencies.each do |entry|
                    unless Information::Parser::DependencyFilter.matches?(entry)
                        raise ArgumentError.new(Default::InvalidExclusion % entry.inspect)
                    end
                end
                settings.additionalDependencies.each do |entry|
                    parseAdditionalDependency(entry)
                end
                settings.environment.each do |variable|
                    variable.validate
                end
                return settings
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.parseAdditionalDependency(entry : String) : Dependency
                match = Default::DependencyRequest.match(entry)

                unless match && Information::Parser::DependencyVersionWithOptionsFilter.matches?(entry)
                    raise ArgumentError.new(Default::InvalidDependency % entry.inspect)
                end

                constraint = match[2]?

                unless constraint && Default::VersionConstraint.matches?(constraint)
                    raise ArgumentError.new(Default::InvalidDependency % entry.inspect)
                end
                if constraint.starts_with?('=') && constraint.includes?('~')
                    raise ArgumentError.new(Default::InvalidDependency % entry.inspect)
                end
                constraint.split(" ~ ").each do |part|
                    SemanticVersion.parse(part.tr("<>=", ""))
                end
                return Information::Parser.parseDependencyDescriptor(entry)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Replacing a value keeps every other variable, option and restriction intact.
            def setVariable(name : String, value : String?)
                variable = EnvironmentVariable.new(name: name, value: value || "")
                variable.validate
                @environment.reject! { |entry| entry.name == name }
                if value
                    @environment << variable
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
