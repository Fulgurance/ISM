require "set"

module ISM

    module KernelDependencySolver

        extend self

        module KconfigPatterns
            ConditionValue = /\A(?:[A-Za-z0-9_]+|-?[0-9]+|"(?:\\.|[^"\\])*")\z/
            EnabledSetting = /\ACONFIG_([A-Za-z0-9_]+)=([nmy])\z/
            ConfigAssignment = /\ACONFIG_([A-Za-z0-9_]+)=/
            DisabledSetting = /\A# CONFIG_([A-Za-z0-9_]+) is not set\z/
            SymbolName = /\A[A-Za-z0-9_]*[A-Za-z_][A-Za-z0-9_]*\z/
        end

        # Represents a condition or a group of conditions.
        class KconfigCondition
            getter operator : String
            getter value : String
            getter children : Array(KconfigCondition)

            # Creates a leaf or an operator node.
            # Example: KconfigCondition.new("VALUE", "USB") creates a USB leaf.
            def initialize(@operator : String,
                           @value : String = "",
                           @children = Array(KconfigCondition).new)
            end

            # Writes the expression using Crystal’s standard printing method.
            # Example: printing the tree for USB && PCI writes "(USB && PCI)".
            def to_s(io : IO) : Nil
                case @operator
                when "VALUE"
                    io << @value
                when "!"
                    io << "!"
                    @children[0].to_s(io)
                else
                    io << "("
                    @children[0].to_s(io)
                    io << " #{@operator} "
                    @children[1].to_s(io)
                    io << ")"
                end
            end
        end

        # Builds a condition tree by recursively splitting an expression.
        # Example: parseKconfigConditions("USB && !EXPERT") returns an AND node.
        def parseKconfigConditions(conditions : String) : KconfigCondition
            conditions = conditions.strip

            if conditions.empty?
                raise "Empty condition"
            end

            if condition = parseKconfigBinary(conditions: conditions, operators: ["||", "&&"])
                return condition
            end

            # Handle negation.
            if conditions.starts_with?("!")
                return KconfigCondition.new(
                    "!",
                    "",
                    [
                        parseKconfigConditions(conditions: conditions[1..])
                    ]
                )
            end

            if condition = parseKconfigBinary(conditions: conditions, operators: ["!=", "<=", ">=", "=", "<", ">"])
                return condition
            end

            # Remove surrounding parentheses and parse their contents.
            if conditions.starts_with?("(") &&
                 conditions.ends_with?(")")
                return parseKconfigConditions(
                    conditions: conditions[1, conditions.size - 2]
                )
            end

            # Validate a terminal symbol or literal.
            unless conditions.matches?(KconfigPatterns::ConditionValue)
                raise "Invalid condition: #{conditions}"
            end

            # No operator remains: this is a symbol or constant.
            return KconfigCondition.new("VALUE", conditions)
        end

        # Splits at the first matching precedence level and parses both operands.
        # Example: A && (B || C) splits at &&, outside the parentheses.
        private def parseKconfigBinary(conditions : String, operators : Array(String)) : KconfigCondition?
            operators.each do |operator|
                if index = findKconfigOperator(conditions: conditions, operator: operator)
                    left = parseKconfigConditions(conditions: conditions[0, index])
                    right = parseKconfigConditions(conditions: conditions[(index + operator.size)..])
                    return KconfigCondition.new(operator, "", [left, right])
                end
            end

            return nil
        end

        # Finds the first occurrence outside parentheses and quoted strings.
        # Example: findKconfigOperator("A && (B || C)", "||") returns nil.
        private def findKconfigOperator(conditions : String, operator : String) : Int32?
            depth = 0
            index = 0
            quoted = false
            escaped = false

            while index < conditions.size
                character = conditions[index]

                # Ignore operators inside quoted strings.
                if quoted
                    if escaped
                        escaped = false
                    elsif character == '\\'
                        escaped = true
                    elsif character == '"'
                        quoted = false
                    end
                elsif character == '"'
                    quoted = true
                elsif character == '('
                    depth += 1
                elsif character == ')'
                    depth -= 1

                    if depth < 0
                        raise "Unexpected parenthesis"
                    end
                elsif depth == 0
                    if matchesKconfigOperator(conditions: conditions, operator: operator, index: index)
                        return index
                    end
                end

                index += 1
            end

            unless depth == 0
                raise "Unbalanced parentheses"
            end

            if quoted
                raise "Unterminated string"
            end

            nil
        end

        # Checks for the exact operator at the given character position.
        # Example: matchesKconfigOperator("A >= B", ">", 2) returns false.
        private def matchesKconfigOperator(conditions : String, operator : String, index : Int32) : Bool
            unless conditions[index, operator.size] == operator
                return false
            end

            case operator
            when "="
                index == 0 || !['!', '<', '>'].includes?(conditions[index - 1])
            when "<", ">"
                conditions[index + 1]? != '='
            else
                true
            end
        end

        enum KconfigTristate : UInt8
            No = 0
            Yes = 1
            Module = 2

            # Converts a .config value to the enum or raises for invalid input.
            # Example: KconfigTristate.fromConfig("m") returns Module.
            def self.fromConfig(value : String) : self
                case value
                when "n"
                    No
                when "m"
                    Module
                when "y"
                    Yes
                else
                    raise ArgumentError.new("Invalid tristate value: #{value}")
                end
            end

            # Returns the lowercase setting used in .config files.
            # Example: KconfigTristate::Module.toConfig returns "m".
            def toConfig : String
                case self
                when No
                    "n"
                when Module
                    "m"
                when Yes
                    "y"
                else
                    raise ArgumentError.new("Invalid tristate value: #{value}")
                end
            end

            # Returns the Kconfig strength used to compare settings.
            # Example: Module ranks below Yes, even though its stored value is higher.
            def rank : Int32
                case self
                when No
                    0
                when Module
                    1
                when Yes
                    2
                else
                    raise ArgumentError.new("Invalid tristate value: #{value}")
                end
            end

            # Applies tristate negation.
            # Example: Yes becomes No, and Module stays Module.
            def negate : self
                case self
                when No
                    Yes
                when Yes
                    No
                else
                    Module
                end
            end
        end

        # Reads .config text from the supplied path.
        # Example: readKernelConfiguration(configPath: ".config") loads the current file.
        def readKernelConfiguration(configPath : String) : String
            return File.read(configPath)
        end

        # Reads Boolean and tristate settings from .config text.
        # Example: "CONFIG_USB=m" becomes a setting named USB with value Module.
        def readKconfigTristates(configText : String) : Hash(String, KconfigTristate)
            settings = Hash(String, KconfigTristate).new
            configText.each_line do |line|
                if match = KconfigPatterns::EnabledSetting.match(line.strip)
                    settings[match[1]] = KconfigTristate.fromConfig(value: match[2])
                elsif match = KconfigPatterns::DisabledSetting.match(line.strip)
                    settings[match[1]] = KconfigTristate::No
                end
            end

            settings
        end

        class KconfigCondition
            # Computes the dependency value from the current settings.
            # Example: USB=m and PCI=y make USB && PCI evaluate to Module.
            def evaluate(settings : Hash(String, KconfigTristate)) : KconfigTristate
                case operator
                when "VALUE"
                    if constant = tristateConstant
                        constant
                    else
                        unless value.matches?(KconfigPatterns::SymbolName)
                            raise ArgumentError.new("Expected a Boolean or tristate symbol: #{value}")
                        end

                        settings.fetch(value, KconfigTristate::No)
                    end
                when "!"
                    children[0].evaluate(settings: settings).negate
                when "&&", "||"
                    left = children[0].evaluate(settings: settings)
                    right = children[1].evaluate(settings: settings)

                    if operator == "&&"
                        {left, right}.min_by { |state| state.rank }
                    else
                        {left, right}.max_by { |state| state.rank }
                    end
                when "=", "!="
                    equal = children[0].evaluate(settings: settings) == children[1].evaluate(settings: settings)

                    if equal == (operator == "=")
                        return KconfigTristate::Yes
                    end

                    return KconfigTristate::No
                else
                    raise ArgumentError.new("Unsupported Kconfig comparison: #{self}")
                end
            end

            # Converts a literal n, m, or y. Symbol names return nil.
            # Example: the leaf "y" returns Yes, while the leaf "USB" returns nil.
            private def tristateConstant : KconfigTristate?
                if {"n", "m", "y"}.includes?(value)
                    KconfigTristate.fromConfig(value: value)
                end
            end


        end

        # A small catalog entry. A setting of n is allowed even if its dependency fails.
        record KernelFeature, name : String, modular : Bool, dependency : KconfigCondition do
            # Parses a dependency and creates a feature catalog entry.
            # Example: KernelFeature.define("CAMERA", modular: true, dependsOn: "USB").
            def self.define(name : String, modular : Bool = false, dependsOn : String = "y") : self
                new(name: name, modular: modular, dependency: KernelDependencySolver.parseKconfigConditions(conditions: dependsOn))
            end
        end

        class KconfigCondition
            # Lists distinct symbols that must be assigned before evaluating the tree.
            # Example: USB && (USB || y) returns ["USB"].
            def referencedSymbols : Array(String)
                if operator == "VALUE"
                    if tristateConstant
                        [] of String
                    else
                        [value]
                    end
                else
                    children.flat_map { |condition| condition.referencedSymbols }.uniq
                end
            end
        end

        # Return one valid .config for this catalog, or nil if the requests conflict.
        # A request pins a feature to exactly n, m, or y. Existing settings guide the
        # search, and unrequested features default to n when possible.
        # A hash pins exact settings. A list requires each named feature to be enabled.
        # Example: solveKernelConfig(features, ["USB_CAMERA"], buildPreference: KconfigTristate::Module)
        # tries USB_CAMERA=m before USB_CAMERA=y.
        # Example: pass configPath: ".config" to start from a generated kernel config.
        # Explicit preferred settings override the settings read from the file.
        def solveKernelConfig(features : Array(KernelFeature),
                              requested : Hash(String, KconfigTristate) | Hash(String, KconfigTristate?) | Array(String),
                              preferred : Hash(String, KconfigTristate) = {} of String => KconfigTristate,
                              buildPreference : KconfigTristate? = nil,
                              configPath : String? = nil,
                              fixedSettings : Hash(String, KconfigTristate) = {} of String => KconfigTristate) : String?
            if buildPreference && buildPreference.no?
                raise ArgumentError.new("Build preference must be Module or Yes")
            end

            baseline = ""

            if configPath
                baseline = readKernelConfiguration(configPath: configPath)
            end

            startingSettings = readKconfigTristates(configText: baseline).merge(preferred)
            targets = kernelTargets(requested: requested)
            dependencies = checkKernelCatalog(features: features, requested: targets, preferred: startingSettings.merge(fixedSettings))
            # Checking fixed symbols first usually exposes conflicts sooner.
            ordered = features.sort_by do |feature|
                if targets.has_key?(feature.name)
                    0
                else
                    1
                end
            end

            settings = fixedSettings.dup

            unless assignKernelFeatures(
                ordered: ordered,
                dependencies: dependencies,
                requested: targets,
                preferred: startingSettings,
                buildPreference: buildPreference,
                settings: settings,
                index: 0
            )
                return nil
            end

            renderKernelConfig(features: features, settings: settings, baseline: baseline)
        end

        # Converts requests to target settings. A nil target means either m or y.
        # Example: ["USB"] becomes a request to enable USB in either available form.
        private def kernelTargets(requested : Hash(String, KconfigTristate) | Hash(String, KconfigTristate?) | Array(String)) : Hash(String, KconfigTristate?)
            targets = {} of String => KconfigTristate?

            if requested.is_a?(Array)
                requested.each do |name|
                    targets[name] = nil
                end
            else
                requested.each do |name, state|
                    targets[name] = state
                end
            end

            targets
        end

        # Checks catalog names, requests, and dependency expressions before searching.
        # Example: a feature depending on missing USB raises an argument error.
        private def checkKernelCatalog(features : Array(KernelFeature),
                                       requested : Hash(String, KconfigTristate?),
                                       preferred : Hash(String, KconfigTristate)) : Array(Tuple(KernelFeature, Array(String)))
            names = features.map { |feature| feature.name }

            unless names.uniq == names
                raise ArgumentError.new("Duplicate feature in catalog")
            end

            features.each do |feature|
                unless feature.name.matches?(KconfigPatterns::SymbolName) && !{"n", "m", "y"}.includes?(feature.name)
                    raise ArgumentError.new("Invalid feature name: #{feature.name}")
                end

                if feature.name == "MODULES" && feature.modular
                    raise ArgumentError.new("MODULES must be Boolean")
                end
            end

            requested.each_key do |name|
                unless names.includes?(name)
                    raise ArgumentError.new("Unknown requested feature: #{name}")
                end
            end

            features.map do |feature|
                refs = feature.dependency.referencedSymbols
                unknown = refs.reject { |symbol| names.includes?(symbol) || preferred.has_key?(symbol) }

                unless unknown.empty?
                    raise ArgumentError.new("Unknown dependencies for #{feature.name}: #{unknown.join(", ")}")
                end

                # Check the supported expression syntax even for features left disabled.
                feature.dependency.evaluate(settings: preferred)
                {feature, refs}
            end
        end

        # Keeps baseline lines outside the catalog and writes solved settings once.
        # Example: an existing CONFIG_LOCALVERSION string survives a PCI change.
        private def renderKernelConfig(features : Array(KernelFeature),
                                       settings : Hash(String, KconfigTristate),
                                       baseline : String) : String
            managed = features.map { |feature| feature.name }.to_set

            String.build do |io|
                baseline.each_line do |line|
                    if keepBaselineLine(line: line, managed: managed)
                        io.puts line
                    end
                end

                features.each do |feature|
                    state = settings[feature.name]

                    if state.no?
                        io.puts "# CONFIG_#{feature.name} is not set"
                    else
                        io.puts "CONFIG_#{feature.name}=#{state.toConfig}"
                    end
                end
            end
        end

        # Drops baseline entries that the solver will write, including unset entries.
        # Example: "# CONFIG_PCI is not set" is dropped when the solver manages PCI.
        private def keepBaselineLine(line : String, managed : Set(String)) : Bool
            text = line.strip
            match = KconfigPatterns::ConfigAssignment.match(text) || KconfigPatterns::DisabledSetting.match(text)

            if match
                return !managed.includes?(match[1])
            end

            true
        end

        # Tries each candidate for one feature, then recurses to the next feature.
        # Example: if PCI=y causes a conflict, the search can retry with PCI=n.
        private def assignKernelFeatures(
            ordered : Array(KernelFeature),
            dependencies : Array(Tuple(KernelFeature, Array(String))),
            requested : Hash(String, KconfigTristate?),
            preferred : Hash(String, KconfigTristate),
            buildPreference : KconfigTristate?,
            settings : Hash(String, KconfigTristate),
            index : Int32
        ) : Bool
            if index == ordered.size
                return true
            end

            feature = ordered[index]
            candidates = featureCandidates(
                feature: feature,
                fixed: requested[feature.name]?,
                required: requested.has_key?(feature.name),
                preferred: preferred.fetch(feature.name, KconfigTristate::No),
                buildPreference: buildPreference
            )

            candidates.each do |state|
                settings[feature.name] = state

                complete = index == ordered.size - 1

                if dependenciesFit(dependencies: dependencies, settings: settings, complete: complete) &&
                     assignKernelFeatures(
                         ordered: ordered,
                         dependencies: dependencies,
                         requested: requested,
                         preferred: preferred,
                         buildPreference: buildPreference,
                         settings: settings,
                         index: index + 1
                     )
                    return true
                end
            end

            settings.delete(feature.name)
            false
        end

        # Lists settings to try, with the preferred setting first when available.
        # Example: a Boolean pinned to Module has no candidates.
        private def featureCandidates(feature : KernelFeature, fixed : KconfigTristate?,
                                      required : Bool, preferred : KconfigTristate,
                                      buildPreference : KconfigTristate?) : Array(KconfigTristate)
            allowed = [KconfigTristate::No, KconfigTristate::Yes]

            if feature.modular
                allowed << KconfigTristate::Module
            end

            if fixed
                if allowed.includes?(fixed)
                    return [fixed]
                end

                return [] of KconfigTristate
            end

            if required
                allowed.delete(KconfigTristate::No)
            end

            allowed.sort_by do |state|
                candidatePriority(state: state, preferred: preferred, buildPreference: buildPreference)
            end
        end

        # Orders candidates by the saved on/off setting and the preferred build mode.
        # Example: for a disabled tristate with a module preference, try n, m, then y.
        private def candidatePriority(state : KconfigTristate, preferred : KconfigTristate,
                                      buildPreference : KconfigTristate?) : Int32
            if buildPreference
                if state.no?
                    if preferred.no?
                        return 0
                    end

                    return 3
                end

                if state == buildPreference
                    return 1
                end

                return 2
            end

            if state == preferred
                return 0
            end

            state.rank + 1
        end

        # Rejects assignments that violate any dependency ready to be checked.
        # Example: USB_CAMERA=y fails when all its dependencies are assigned and USB=m.
        private def dependenciesFit(dependencies : Array(Tuple(KernelFeature, Array(String))),
                                    settings : Hash(String, KconfigTristate), complete : Bool) : Bool
            modules = settings["MODULES"]?
            dependencies.all? do |entry, refs|
                assigned = settings[entry.name]?

                if assigned.nil? || assigned.no?
                    next true
                end

                if assigned.module? && ((modules && modules.no?) || (modules.nil? && complete))
                    next false
                end

                unless refs.all? { |symbol| settings.has_key?(symbol) }
                    next true
                end

                limit = entry.dependency.evaluate(settings: settings)
                # Boolean options can be visible when the dependency evaluates to m.
                if entry.modular
                    assigned.rank <= limit.rank
                else
                    !limit.no?
                end
            end
        end

    end

end
