module ISM

    class Software

        # Keep explicit choices independent of the current defaults in Information.inf.
        module SelectionSettings

            getter enabledOptions = Array(String).new
            getter disabledOptions = Array(String).new
            getter selectedDependencies = Array(String).new

            # For example, selecting a different pass replaces the former explicit pass.
            def record(software : Information, optionName : String? = nil)
                if optionName
                    @enabledOptions.delete(optionName)
                    @disabledOptions.delete(optionName)

                    if software.options.any? { |option| option.name == optionName && option.active }
                        @enabledOptions.reject! do |name|
                            software.options.any? { |option| option.name == name && !option.active }
                        end
                        @enabledOptions << optionName
                    else
                        @disabledOptions << optionName
                    end
                end

                @selectedDependencies = software.selectedDependencies.dup
            end

            def apply(software : Information)
                @disabledOptions.each do |name|
                    if software.optionExist(name)
                        software.disableOption(name)
                    end
                end

                @enabledOptions.each do |name|
                    if software.optionExist(name)
                        software.enableOption(name)
                    end
                end

                @selectedDependencies.each do |name|
                    software.selectUniqueDependency(name)
                end
            end

            def save(path : String)
                Dir.mkdir_p(File.dirname(path))
                Core::OperationGuard.publishConfiguration(path: path, configuration: self)
                Ism.invalidateSoftwareSettings
            end

        end

        @[ISM::Core::Data::JoinedFields]
        class Settings

            include ISM::Core::Data::Exportable
            include SelectionSettings

            module Default

                DependencyRequest = /\A((?:@[\w-]+:)?[\w.-]+)([<>=].*?)?(\([\w.-]+(?:,[\w.-]+)*\))?\z/
                VersionConstraint = /\A(?:=|[<>]=?)\d+\.\d+\.\d+(?:[-+][\w.-]+)?(?: ~ [<>]=?\d+\.\d+\.\d+(?:[-+][\w.-]+)?)?\z/
                InvalidDependency = "Invalid additional dependency %s. Use a software name or a dependency descriptor."
                InvalidExclusion = "Invalid excluded dependency %s. Expected @Port:Software."
                AnyVersion = ">=0.0.0"

            end

            getter excludedDependencies = Array(String).new
            getter additionalDependencies = Array(String).new
            property blocked = false
            getter environment = Array(EnvironmentVariable).new

            # An empty version names the parent scope, which also applies to future releases.
            def self.path(root : String, port : String, name : String, version : String = "") : String
                return File.join(root, Path::SettingsSoftwaresDirectory, port, name, version, Filename::SoftwareSettings)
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
            end

            def self.parseAdditionalDependency(entry : String) : Dependency
                match = Default::DependencyRequest.match(entry)
                raise ArgumentError.new(Default::InvalidDependency % entry.inspect) unless match && Information::Parser::DependencyVersionWithOptionsFilter.matches?(entry)
                constraint = match[2]?
                raise ArgumentError.new(Default::InvalidDependency % entry.inspect) unless constraint && Default::VersionConstraint.matches?(constraint)
                raise ArgumentError.new(Default::InvalidDependency % entry.inspect) if constraint.starts_with?('=') && constraint.includes?('~')
                constraint.split(" ~ ").each do |part|
                    SemanticVersion.parse(part.tr("<>=", ""))
                end
                return Information::Parser.parseDependencyDescriptor(entry)
            end

            # Replacing a value keeps every other variable, option and restriction intact.
            def setVariable(name : String, value : String?)
                variable = EnvironmentVariable.new(name: name, value: value || "")
                variable.validate
                @environment.reject! { |entry| entry.name == name }
                if value
                    @environment << variable
                end
            end

        end

        class Information

            # Component selections have their own file. A blacklist never configures a component.
            def saveSelection(optionName : String? = nil)
                path = settingsFilePath
                settings = isSystemComponent ? ComponentSettings.load(path: path) : Settings.load(path: path)
                settings.record(software: self, optionName: optionName)
                settings.save(path: path)
            end

        end

    end

end
