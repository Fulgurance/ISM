module ISM

    module KernelConfiguration

        module Default

            ConflictingKernelRequirementsForConfigAndText = "Conflicting kernel requirements for CONFIG_%s: %s and %s"
            APackageNeedsConfigEnabledButRecordedText = "A package needs CONFIG_%s enabled, but %s recorded %s"
            AmbiguousKernelMigration = "CONFIG_%s has no unambiguous transitional replacement for %s%s"
            MissingKernelSymbol = "CONFIG_%s is absent from the selected kernel for %s%s"
            ASoftwareNeedsConfigEnabledButIsmRecordedText = "A software needs CONFIG_%s enabled, but ISM recorded %s"
            SavedKernelOptionText = "saved kernel option"
            KernelRequirementOriginSuffix = " (required by %s)"
            InvalidKernelSymbolText = "Invalid kernel symbol: %s"
            InvalidStringValueForText = "Invalid string value for %s"
            InvalidKernelSettingForText = "Invalid kernel setting %s for %s"
            KernelSymbolMustBeEnabled = "CONFIG_%s must be enabled"
            KernelValueMismatch = "CONFIG_%s=%s (Kconfig produced %s)"

            module Patterns

                Number = /\A(?:-?[0-9]+|0[xX][0-9a-fA-F]+)\z/
                InvalidString = /[\x00\r\n]/
                ConfigValue = /\ACONFIG_([A-Za-z0-9_]+)=(.*)\z/

            end

        end

        alias State = KernelDependencySolver::Default::KconfigTristate

        # Combines package requirements with exact values recorded by ISM.
        # Example: CONFIG_USB from a package means enabled; a recorded module pins m.
        def self.requirements(packages : Array(Software::Information), recorded : Array(NeededKernelOption))
            targets = Hash(String, State?).new
            exact = Hash(String, String).new

            packages.each do |software|
                software.kernelDependencies.each do |symbol|
                    targets[symbolName(symbol: symbol)] = nil
                end
            end

            recorded.each do |option|
                name = symbolName(symbol: option.name)
                value = recordedValue(option: option)

                if existing = exact[name]?
                    if existing != value
                        raise ArgumentError.new((ISM::KernelConfiguration::Default::ConflictingKernelRequirementsForConfigAndText % {name, existing, value}))
                    end
                end

                if targets.has_key?(name) && !{"m", "y"}.includes?(value)
                    raise ArgumentError.new((ISM::KernelConfiguration::Default::APackageNeedsConfigEnabledButRecordedText % {name, CommandLine::Default::Name, value}))
                end

                exact[name] = value

                if {"n", "m", "y"}.includes?(value)
                    targets[name] = State.fromConfig(value: value)
                end
            end

            return {targets, exact}
        end

        # Resolves only explicit Kconfig migrations and merges requirements for the replacement.
        # Example: an enabled OLD and an exact NEW=n are reported as a conflict.
        def self.resolveRequirements(catalog : KernelOptionCatalog, targets : Hash(String, State?), exact : Hash(String, String),
                                architecture : String, packages : Array(Software::Information), recorded : Array(NeededKernelOption))
            resolvedTargets = Hash(String, State?).new
            resolvedExact = Hash(String, String).new

            (targets.keys | exact.keys).each do |name|
                resolvedName = name

                if catalog.transitional?(name: name)
                    replacement = catalog.transitionalReplacement(name: name)

                    if !replacement
                        origins = requirementOrigins(name: name, packages: packages, recorded: recorded)
                        raise ArgumentError.new((ISM::KernelConfiguration::Default::AmbiguousKernelMigration % {name, architecture, origins}))
                    end

                    resolvedName = replacement
                elsif !catalog.definitions.has_key?(name)
                    origins = requirementOrigins(name: name, packages: packages, recorded: recorded)
                    raise ArgumentError.new((ISM::KernelConfiguration::Default::MissingKernelSymbol % {name, architecture, origins}))
                end

                if targets.has_key?(name) && targets[name].nil?
                    resolvedTargets[resolvedName] = nil
                end

                value = exact[name]?

                if value
                    previous = resolvedExact[resolvedName]?

                    if previous && previous != value
                        raise ArgumentError.new((ISM::KernelConfiguration::Default::ConflictingKernelRequirementsForConfigAndText % {resolvedName, previous, value}))
                    end

                    resolvedExact[resolvedName] = value
                end
            end

            resolvedExact.each do |name, value|
                if resolvedTargets.has_key?(name) && !{"m", "y"}.includes?(value)
                    raise ArgumentError.new((ISM::KernelConfiguration::Default::ASoftwareNeedsConfigEnabledButIsmRecordedText % {name, value}))
                end

                if {"n", "m", "y"}.includes?(value)
                    resolvedTargets[name] = State.fromConfig(value: value)
                end
            end

            return {resolvedTargets, resolvedExact}
        end

        # Identifies the source of a missing requirement using the original symbol name.
        # Example: an unknown symbol lists the software version or saved kernel option that requested it.
        private def self.requirementOrigins(name : String, packages : Array(Software::Information), recorded : Array(NeededKernelOption)) : String
            origins = Array(String).new

            packages.each do |software|
                if software.kernelDependencies.any? { |symbol| symbolName(symbol: symbol) == name }
                    origins << software.fullVersionName
                end
            end

            if recorded.any? { |option| symbolName(symbol: option.name) == name }
                origins << ISM::KernelConfiguration::Default::SavedKernelOptionText
            end

            if origins.empty?
                return ""
            end

            return (ISM::KernelConfiguration::Default::KernelRequirementOriginSuffix % {origins.uniq.join(", ")})
        end

        # Checks the symbol syntax used in both software metadata and .config files.
        # Example: CONFIG_USB and USB both refer to the symbol USB.
        private def self.symbolName(symbol : String) : String
            name = symbol.strip.lchop("CONFIG_")

            if !KernelDependencySolver::Default::KconfigPatterns::SymbolName.matches?(name)
                raise ArgumentError.new((ISM::KernelConfiguration::Default::InvalidKernelSymbolText % {symbol}))
            end

            return name
        end

        # Converts recorded settings to the corresponding .config value.
        # Example: a recorded string is quoted and embedded quotes are escaped.
        private def self.recordedValue(option : NeededKernelOption) : String
            case option.state
            when "enable", "y"
                return "y"
            when "module", "m"
                return "m"
            when "disable", "n"
                return "n"
            when "string"
                if Default::Patterns::InvalidString.matches?(option.value)
                    raise ArgumentError.new((ISM::KernelConfiguration::Default::InvalidStringValueForText % {option.name}))
                end

                escaped = option.value.gsub("\\") { "\\\\" }.gsub("\"") { "\\\"" }
                return "\"#{escaped}\""
            when "value"
                if Default::Patterns::Number.matches?(option.value)
                    return option.value
                end
            end

            raise ArgumentError.new((ISM::KernelConfiguration::Default::InvalidKernelSettingForText % {option.state, option.name}))
        end

        # Replaces settings by name while preserving unrelated .config lines.
        # Example: replacing USB=n with USB=m leaves CONFIG_LOCALVERSION intact.
        def self.applySettings(config : String, changes : Hash(String, String)) : String
            String.build do |io|
                config.each_line do |line|
                    match = Default::Patterns::ConfigValue.match(line) || KernelDependencySolver::Default::KconfigPatterns::DisabledSetting.match(line)

                    if !match || !changes.has_key?(match[1])
                        io.puts line
                    end
                end

                changes.each do |name, value|
                    if value == "n"
                        io.puts "# CONFIG_#{name} is not set"
                    else
                        io.puts "CONFIG_#{name}=#{value}"
                    end
                end
            end
        end

        # Lists requirements the kernel dropped or changed during normalization.
        # Example: an exact m requirement fails if Kconfig changes it to y.
        def self.unmetRequirements(config : String, targets : Hash(String, State?), exact : Hash(String, String)) : Array(String)
            actual = Hash(String, String).new

            config.each_line do |line|
                if match = Default::Patterns::ConfigValue.match(line)
                    actual[match[1]] = match[2]
                end
            end

            result = Array(String).new

            targets.each do |name, target|
                if !target && !{"m", "y"}.includes?(actual[name]? || "n")
                    result << (ISM::KernelConfiguration::Default::KernelSymbolMustBeEnabled % {name})
                end
            end

            exact.each do |name, expected|
                observed = actual[name]? || "n"

                if observed != expected
                    result << (ISM::KernelConfiguration::Default::KernelValueMismatch % {name, expected, observed})
                end
            end

            return result
        end

    end

end
