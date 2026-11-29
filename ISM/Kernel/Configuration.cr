module ISM

    module KernelConfiguration

        extend self

        alias State = KernelDependencySolver::KconfigTristate

        module Patterns

            Number = /\A(?:-?[0-9]+|0[xX][0-9a-fA-F]+)\z/
            InvalidString = /[\x00\r\n]/
            ConfigValue = /\ACONFIG_([A-Za-z0-9_]+)=(.*)\z/

        end

        # Combines package requirements with exact values recorded by ISM.
        # Example: CONFIG_USB from a package means enabled; a recorded module pins m.
        def requirements(packages : Array(Software::Information), recorded : Array(NeededKernelOption))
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
                        raise ArgumentError.new("Conflicting kernel requirements for CONFIG_#{name}: #{existing} and #{value}")
                    end
                end

                if targets.has_key?(name) && !{"m", "y"}.includes?(value)
                    raise ArgumentError.new("A package needs CONFIG_#{name} enabled, but #{CommandLine::Default::Name} recorded #{value}")
                end

                exact[name] = value

                if {"n", "m", "y"}.includes?(value)
                    targets[name] = State.fromConfig(value: value)
                end
            end

            return {targets, exact}
        end

        # Checks the symbol syntax used in both software metadata and .config files.
        # Example: CONFIG_USB and USB both refer to the symbol USB.
        private def symbolName(symbol : String) : String
            name = symbol.strip.lchop("CONFIG_")

            if !KernelDependencySolver::KconfigPatterns::SymbolName.matches?(name)
                raise ArgumentError.new("Invalid kernel symbol: #{symbol}")
            end

            return name
        end

        # Converts recorded settings to the corresponding .config value.
        # Example: a recorded string is quoted and embedded quotes are escaped.
        private def recordedValue(option : NeededKernelOption) : String
            case option.state
            when "enable", "y"
                return "y"
            when "module", "m"
                return "m"
            when "disable", "n"
                return "n"
            when "string"
                if Patterns::InvalidString.matches?(option.value)
                    raise ArgumentError.new("Invalid string value for #{option.name}")
                end

                escaped = option.value.gsub("\\") { "\\\\" }.gsub("\"") { "\\\"" }
                return "\"#{escaped}\""
            when "value"
                if Patterns::Number.matches?(option.value)
                    return option.value
                end
            end

            raise ArgumentError.new("Invalid kernel setting #{option.state} for #{option.name}")
        end

        # Replaces settings by name while preserving unrelated .config lines.
        # Example: replacing USB=n with USB=m leaves CONFIG_LOCALVERSION intact.
        def applySettings(config : String, changes : Hash(String, String)) : String
            String.build do |io|
                config.each_line do |line|
                    match = Patterns::ConfigValue.match(line) || KernelDependencySolver::KconfigPatterns::DisabledSetting.match(line)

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
        def unmetRequirements(config : String, targets : Hash(String, State?), exact : Hash(String, String)) : Array(String)
            actual = Hash(String, String).new

            config.each_line do |line|
                if match = Patterns::ConfigValue.match(line)
                    actual[match[1]] = match[2]
                end
            end

            result = Array(String).new

            targets.each do |name, target|
                if !target && !{"m", "y"}.includes?(actual[name]? || "n")
                    result << "CONFIG_#{name} must be enabled"
                end
            end

            exact.each do |name, expected|
                observed = actual[name]? || "n"

                if observed != expected
                    result << "CONFIG_#{name}=#{expected} (Kconfig produced #{observed})"
                end
            end

            return result
        end

    end

end
