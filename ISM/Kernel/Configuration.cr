module ISM

    module KernelConfiguration

        module Default

            ConflictingKernelRequirementsForConfigAndText = "Conflicting kernel requirements for CONFIG_%s: %s and %s"
            SoftwareNeedsConfigEnabledButRecordedText = "CONFIG_%s must be enabled, but another requirement specifies %s"
            AmbiguousKernelMigration = "CONFIG_%s has no unambiguous transitional replacement for %s%s"
            MissingKernelSymbol = "CONFIG_%s is absent from the selected kernel for %s%s"
            SavedKernelOptionText = "saved kernel option"
            KernelRequirementOriginSuffix = " (required by %s)"
            InvalidRecipeKernelRequirementText = "Invalid kernel dependency: %s"
            KernelRequirementTypeMismatchText = "CONFIG_%s cannot be set to %s with its declared Kconfig type"
            KernelRequirementOwnerFormat = "%s [%s]"
            InvalidKernelSymbolText = "Invalid kernel symbol: %s"
            InvalidStringValueForText = "Invalid string value for %s"
            InvalidKernelSettingForText = "Invalid kernel setting %s for %s"
            KernelSymbolMustBeEnabled = "CONFIG_%s must be enabled"
            KernelValueMismatch = "CONFIG_%s could not be set to %s"
            KernelSymbolReference = "CONFIG_%s"

            enum FailureKind : UInt8
                Conflict
                MissingSymbol
                AmbiguousMigration
                UnmetRequirements
                SolverLimitation
            end

            module Patterns

                RecipeKernelRequirement = /\ACONFIG_[A-Za-z0-9_]+(?:[ \t]*=[ \t]*(?:[ymn]|-?[0-9]+|0[xX][0-9a-fA-F]+|"(?:[^"\\\x00\r\n]|\\["\\])*"))?\z/
                Number = /\A(?:-?[0-9]+|0[xX][0-9a-fA-F]+)\z/
                IntegerValue = /\A-?[0-9]+\z/
                HexadecimalValue = /\A(?:0[xX])?[0-9a-fA-F]+\z/
                ConfigHexadecimalValue = /\A0[xX][0-9a-fA-F]+\z/
                InvalidString = /[\x00\r\n]/
                ConfigValue = /\ACONFIG_([A-Za-z0-9_]+)=(.*)\z/

            end

        end

        # Carries a resolution problem that the user can explore.
        # Example: a missing symbol keeps the name from the original recipe.
        class ResolutionFailure < ArgumentError

            getter kind : Default::FailureKind
            getter details : Array(String)
            getter unresolvedSymbol : String?
            getter replacementCandidates : Array(String)

            def initialize(@kind : Default::FailureKind, message : String,
                           @details = Array(String).new, @unresolvedSymbol : String? = nil,
                           @replacementCandidates = Array(String).new)
                super(message)
            end

            # Returns true when it is worth trying another valid starting configuration.
            def canRetry? : Bool
                return @kind.unmet_requirements? || @kind.solver_limitation?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        # Adds the software version or saved option to the original requirement diagnostic.
        def self.requirementFailure(kind : Default::FailureKind, name : String, message : String,
                                    packages : Array(Software::Information), recorded : Array(NeededKernelOption),
                                    relatedName : String? = nil) : ResolutionFailure
            details = [requirementReference(name: name, packages: packages, recorded: recorded)]

            if relatedName && relatedName != name
                details << requirementReference(name: relatedName, packages: packages, recorded: recorded)
            end
            return ResolutionFailure.new(kind: kind, message: message, details: details)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Combines package requirements with exact values recorded by ISM.
        # Example: CONFIG_USB from a package means enabled; a recorded module pins m.
        def self.requirements(packages : Array(Software::Information), recorded : Array(NeededKernelOption))
            targets = Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?).new
            exact = Hash(String, String).new

            packages.each do |software|
                software.kernelDependencies.each do |requirement|
                    name, value = recipeKernelRequirement(requirement: requirement)

                    if value
                        mergeExactKernelRequirement(name: name, value: value, exact: exact, packages: packages, recorded: recorded)
                    else
                        targets[name] = nil
                    end
                end
            end

            recorded.each do |option|
                name = symbolName(symbol: option.name)
                mergeExactKernelRequirement(name: name, value: recordedValue(option: option), exact: exact, packages: packages, recorded: recorded)
            end

            exact.each do |name, value|
                if targets.has_key?(name) && !{"m", "y"}.includes?(value)
                    message = Default::SoftwareNeedsConfigEnabledButRecordedText % {name, value}
                    raise requirementFailure(kind: Default::FailureKind::Conflict, name: name, message: message, packages: packages, recorded: recorded)
                end

                if {"n", "m", "y"}.includes?(value)
                    targets[name] = ISM::KernelDependencySolver::Default::KconfigTristate.fromConfig(value: value)
                end
            end

            return {targets, exact}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads an enabled or exact requirement, keeping quoted strings intact.
        # Example: CONFIG_LOCALVERSION="=live vm" keeps the equals sign and space.
        def self.recipeKernelRequirement(requirement : String) : Tuple(String, String?)
            if !Default::Patterns::RecipeKernelRequirement.matches?(requirement)
                raise ArgumentError.new(Default::InvalidRecipeKernelRequirementText % {requirement})
            end

            parts = requirement.split('=', 2)
            value = parts[1]?.try { |setting| setting.strip }
            return {symbolName(symbol: parts[0]), value}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Combines exact recipe and saved values without allowing one source to override another.
        private def self.mergeExactKernelRequirement(name : String, value : String, exact : Hash(String, String),
                                                     packages : Array(Software::Information), recorded : Array(NeededKernelOption))
            previous = exact[name]?

            if previous && !sameConfigValue?(expected: previous, observed: value)
                message = Default::ConflictingKernelRequirementsForConfigAndText % {name, previous, value}
                raise requirementFailure(kind: Default::FailureKind::Conflict, name: name, message: message, packages: packages, recorded: recorded)
            end

            exact[name] = value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Resolves only explicit Kconfig migrations and merges requirements for the replacement.
        # Example: an enabled OLD and an exact NEW=n are reported as a conflict.
        def self.resolveRequirements(catalog : KernelOptionCatalog, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?), exact : Hash(String, String),
                                architecture : String, packages : Array(Software::Information), recorded : Array(NeededKernelOption),
                                replacements = Hash(String, String).new, used : Hash(String, String)? = nil)
            resolvedTargets = Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?).new
            resolvedExact = Hash(String, String).new
            targetOrigins = Hash(String, String).new
            exactOrigins = Hash(String, String).new

            (targets.keys | exact.keys).each do |name|
                resolvedName = name

                if catalog.transitional?(name: name) || !catalog.definitions.has_key?(name)
                    replacement = replacementFor(catalog: catalog, name: name, replacements: replacements, used: used)

                    if replacement
                        resolvedName = replacement
                    else
                        raise unresolvedRequirement(catalog: catalog, name: name, architecture: architecture,
                                                    packages: packages, recorded: recorded)
                    end
                end

                if targets.has_key?(name) && targets[name].nil?
                    if !catalog.booleanOrTristate?(name: resolvedName)
                        message = Default::KernelRequirementTypeMismatchText % {resolvedName, "y/m"}
                        raise requirementFailure(kind: Default::FailureKind::Conflict, name: name, message: message, packages: packages, recorded: recorded)
                    end

                    resolvedTargets[resolvedName] = nil
                    targetOrigins[resolvedName] = name
                end

                value = exact[name]?

                if value
                    previous = resolvedExact[resolvedName]?

                    if previous && !sameConfigValue?(expected: previous, observed: value)
                        message = Default::ConflictingKernelRequirementsForConfigAndText % {resolvedName, previous, value}
                        raise requirementFailure(kind: Default::FailureKind::Conflict, name: name, message: message, packages: packages,
                                                 recorded: recorded, relatedName: exactOrigins[resolvedName])
                    end

                    resolvedExact[resolvedName] = value
                    exactOrigins[resolvedName] = name
                end
            end

            resolvedExact.each do |name, value|
                if resolvedTargets.has_key?(name) && !{"m", "y"}.includes?(value)
                    message = Default::SoftwareNeedsConfigEnabledButRecordedText % {name, value}
                    raise requirementFailure(kind: Default::FailureKind::Conflict, name: targetOrigins[name], message: message, packages: packages,
                                             recorded: recorded, relatedName: exactOrigins[name])
                end

                if !kernelValueMatchesType?(catalog: catalog, name: name, value: value)
                    message = Default::KernelRequirementTypeMismatchText % {name, value}
                    raise requirementFailure(kind: Default::FailureKind::Conflict, name: exactOrigins[name], message: message, packages: packages, recorded: recorded)
                end

                if {"n", "m", "y"}.includes?(value)
                    resolvedTargets[name] = ISM::KernelDependencySolver::Default::KconfigTristate.fromConfig(value: value)
                end
            end

            return {resolvedTargets, resolvedExact}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks the declared type before a candidate reaches the solver.
        # Example: a Boolean symbol cannot satisfy an explicit module requirement.
        private def self.kernelValueMatchesType?(catalog : KernelOptionCatalog, name : String, value : String) : Bool
            if catalog.booleanOrTristate?(name: name)
                return value == "y" || value == "n" || (value == "m" && catalog.modular?(name: name))
            end

            case catalog.valueKind(name: name)
            when KernelOptionCatalog::Default::ValueKind::Text
                return value.starts_with?('"')
            when KernelOptionCatalog::Default::ValueKind::Integer
                return !kernelInteger(value: value).nil?
            when KernelOptionCatalog::Default::ValueKind::Hexadecimal
                return Default::Patterns::ConfigHexadecimalValue.matches?(value) && !kernelHexadecimal(value: value).nil?
            else
                return false
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Finds the replacement of an obsolete name, favouring an explicit Kconfig migration.
        # Existing symbols keep their own identity even if a saved replacement exists.
        def self.replacementFor(catalog : KernelOptionCatalog, name : String, replacements : Hash(String, String), used : Hash(String, String)? = nil) : String?
            if catalog.transitional?(name: name)
                explicit = catalog.transitionalReplacement(name: name)

                if explicit
                    return explicit
                end
            elsif catalog.definitions.has_key?(name)
                return nil
            end

            saved = replacements[name]?

            if saved && catalog.editableSymbol?(name: saved)
                if used
                    used[name] = saved
                end
                return saved
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reports a missing or ambiguous name and keeps it available for manual replacement.
        private def self.unresolvedRequirement(catalog : KernelOptionCatalog, name : String, architecture : String,
                                               packages : Array(Software::Information), recorded : Array(NeededKernelOption)) : ResolutionFailure
            origins = requirementOrigins(name: name, packages: packages, recorded: recorded)

            if catalog.transitional?(name: name)
                message = Default::AmbiguousKernelMigration % {name, architecture, origins}
                candidates = catalog.transitionalCandidates(name: name)
                details = candidates.map { |candidate| Default::KernelSymbolReference % {candidate} }
                return ResolutionFailure.new(kind: Default::FailureKind::AmbiguousMigration, message: message, unresolvedSymbol: name, replacementCandidates: details)
            end

            message = Default::MissingKernelSymbol % {name, architecture, origins}
            return ResolutionFailure.new(kind: Default::FailureKind::MissingSymbol, message: message, unresolvedSymbol: name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Formats a symbol reference with the software versions and saved option that request it.
        def self.requirementReference(name : String, packages : Array(Software::Information), recorded : Array(NeededKernelOption)) : String
            return "#{(Default::KernelSymbolReference % {name})}#{requirementOrigins(name: name, packages: packages, recorded: recorded)}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Identifies the source of a missing requirement using the original symbol name.
        # Example: an unknown symbol lists the software version or saved kernel option that requested it.
        private def self.requirementOrigins(name : String, packages : Array(Software::Information), recorded : Array(NeededKernelOption)) : String
            origins = Array(String).new

            packages.each do |software|
                software.kernelDependencies.each do |requirement|
                    symbol, value = recipeKernelRequirement(requirement: requirement)

                    if symbol == name
                        port = ISM::Port.colouredDisplayName(name: software.port)
                        nameText = software.name.colorize(ISM::Core::Colour::Default::Green)
                        versionText = software.version.colorize(ISM::Core::Colour::Default::SoftwareVersion)
                        owner = "#{port}:#{nameText} /#{versionText}/"

                        if value
                            owner = Default::KernelRequirementOwnerFormat % {owner, requirement}
                        end

                        origins << owner
                    end
                end
            end

            if recorded.any? { |option| symbolName(symbol: option.name) == name }
                origins << ISM::KernelConfiguration::Default::SavedKernelOptionText
            end

            if origins.empty?
                return ""
            end

            return (ISM::KernelConfiguration::Default::KernelRequirementOriginSuffix % {origins.uniq.join(", ")})
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks the symbol syntax used in both software metadata and .config files.
        # Example: CONFIG_USB and USB both refer to the symbol USB.
        def self.symbolName(symbol : String) : String
            name = symbol.strip.lchop("CONFIG_")

            if !KernelDependencySolver::Default::KconfigPatterns::SymbolName.matches?(name)
                raise ArgumentError.new((ISM::KernelConfiguration::Default::InvalidKernelSymbolText % {symbol}))
            end

            return name
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
                return quoteKernelString(name: option.name, value: option.value)
            when "value"
                if Default::Patterns::Number.matches?(option.value)
                    return option.value
                end
            end

            raise ArgumentError.new((ISM::KernelConfiguration::Default::InvalidKernelSettingForText % {option.state, option.name}))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Quotes string input for Kconfig, preserving spaces, quotes and backslashes.
        # The value stays on one .config line.
        def self.quoteKernelString(name : String, value : String) : String
            if Default::Patterns::InvalidString.matches?(value)
                raise ArgumentError.new(Default::InvalidStringValueForText % {name})
            end

            escaped = value.gsub("\\") { "\\\\" }.gsub("\"") { "\\\"" }
            return "\"#{escaped}\""
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Accepts only a signed decimal integer and drops insignificant leading zeros.
        def self.kernelInteger(value : String) : String?
            if Default::Patterns::IntegerValue.matches?(value)
                return value.to_i64?.try { |number| number.to_s }
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Accepts hex digits with an optional 0x prefix and formats them for Kconfig.
        def self.kernelHexadecimal(value : String) : String?
            if Default::Patterns::HexadecimalValue.matches?(value)
                number = value.downcase.lchop("0x").to_u64?(base: 16)

                if number
                    return "0x#{number.to_s(base: 16)}"
                end
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Exact numeric requirements compare by value because Kconfig may normalize the spelling.
        # Example: 0x00FF and 0xff are equivalent; quoted strings still match exactly.
        def self.sameConfigValue?(expected : String, observed : String) : Bool
            if expected == observed
                return true
            end

            if Default::Patterns::ConfigHexadecimalValue.matches?(expected) && Default::Patterns::ConfigHexadecimalValue.matches?(observed)
                expectedNumber = kernelHexadecimal(value: expected)
                return !!expectedNumber && expectedNumber == kernelHexadecimal(value: observed)
            end

            expectedNumber = kernelInteger(value: expected)
            return !!expectedNumber && expectedNumber == kernelInteger(value: observed)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads explicit values from a .config, including disabled options.
        # Example: a disabled USB line has the value n.
        def self.configValues(config : String) : Hash(String, String)
            values = Hash(String, String).new

            config.each_line do |line|
                match = Default::Patterns::ConfigValue.match(line)

                if match
                    values[match[1]] = match[2]
                else
                    disabled = KernelDependencySolver::Default::KconfigPatterns::DisabledSetting.match(line)

                    if disabled
                        values[disabled[1]] = "n"
                    end
                end
            end

            return values
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Lists requirements the kernel dropped or changed during normalization.
        # Example: an exact m requirement fails if Kconfig changes it to y.
        def self.unmetRequirements(config : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?), exact : Hash(String, String)) : Array(String)
            return unmetSettings(config: config, targets: targets, exact: exact).values
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keeps the symbol alongside its diagnostic so the explorer can locate its declaration.
        def self.unmetSettings(config : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?), exact : Hash(String, String)) : Hash(String, String)
            actual = configValues(config: config)
            result = Hash(String, String).new

            targets.each do |name, target|
                if !target && !{"m", "y"}.includes?(actual[name]? || "n")
                    result[name] = (ISM::KernelConfiguration::Default::KernelSymbolMustBeEnabled % {name})
                end
            end

            exact.each do |name, expected|
                observed = actual[name]? || "n"

                if !sameConfigValue?(expected: expected, observed: observed)
                    result[name] = (ISM::KernelConfiguration::Default::KernelValueMismatch % {name, expected})
                end
            end

            return result
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
