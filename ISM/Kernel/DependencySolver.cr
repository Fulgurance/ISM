require "set"

module ISM

    module KernelDependencySolver

        module Default

            UnsatisfiedCycleText = "No configuration satisfies the kernel requirements. The dependency graph contains this cycle: %s"

            class UnsatisfiedCycle < Exception
            end

            EmptyConditionText = "Empty condition"
            InvalidConditionText = "Invalid condition: %s"
            UnexpectedParenthesisText = "Unexpected parenthesis"
            UnbalancedParenthesesText = "Unbalanced parentheses"
            UnterminatedStringText = "Unterminated string"
            InvalidTristateValueText = "Invalid tristate value: %s"
            ExpectedABooleanOrTristateSymbolText = "Expected a Boolean or tristate symbol: %s"
            UnsupportedKconfigComparisonText = "Unsupported Kconfig comparison: %s"
            BuildPreferenceMustBeModuleOrYesText = "Build preference must be Module or Yes"
            DuplicateFeatureInCatalogText = "Duplicate feature in catalog"
            InvalidFeatureNameText = "Invalid feature name: %s"
            ModulesMustBeBooleanText = "MODULES must be Boolean"
            UnknownRequestedFeatureText = "Unknown requested feature: %s"
            UnknownDependenciesForText = "Unknown dependencies for %s: %s"

            enum KconfigTristate : UInt8
                No = 0
                Yes = 1
                Module = 2

                # Converts a .config value to the enum or raises for invalid input.
                # Example: Default::KconfigTristate.fromConfig("m") returns Module.
                def self.fromConfig(value : String) : self
                    case value
                    when "n"
                        No
                    when "m"
                        Module
                    when "y"
                        Yes
                    else
                        raise ArgumentError.new((ISM::KernelDependencySolver::Default::InvalidTristateValueText % {value}))
                    end
                end

                # Returns the lowercase setting used in .config files.
                # Example: Default::KconfigTristate::Module.toConfig returns "m".
                def toConfig : String
                    case self
                    when No
                        "n"
                    when Module
                        "m"
                    when Yes
                        "y"
                    else
                        raise ArgumentError.new((ISM::KernelDependencySolver::Default::InvalidTristateValueText % {value}))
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
                        raise ArgumentError.new((ISM::KernelDependencySolver::Default::InvalidTristateValueText % {value}))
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

            module KconfigPatterns
                ConditionValue = /\A(?:[A-Za-z0-9_]+|-?[0-9]+|"(?:\\.|[^"\\])*")\z/
                EnabledSetting = /\ACONFIG_([A-Za-z0-9_]+)=([nmy])\z/
                ConfigAssignment = /\ACONFIG_([A-Za-z0-9_]+)=/
                DisabledSetting = /\A# CONFIG_([A-Za-z0-9_]+) is not set\z/
                SymbolName = /\A[A-Za-z0-9_]*[A-Za-z_][A-Za-z0-9_]*\z/
            end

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
        def self.parseKconfigConditions(conditions : String) : KconfigCondition
            conditions = conditions.strip

            if conditions.empty?
                raise ArgumentError.new(ISM::KernelDependencySolver::Default::EmptyConditionText)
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
            unless conditions.matches?(Default::KconfigPatterns::ConditionValue)
                raise ArgumentError.new(ISM::KernelDependencySolver::Default::InvalidConditionText % {conditions})
            end

            # No operator remains: this is a symbol or constant.
            return KconfigCondition.new("VALUE", conditions)
        end

        # Splits at the first matching precedence level and parses both operands.
        # Example: A && (B || C) splits at &&, outside the parentheses.
        private def self.parseKconfigBinary(conditions : String, operators : Array(String)) : KconfigCondition?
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
        private def self.findKconfigOperator(conditions : String, operator : String) : Int32?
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
                        raise ArgumentError.new(ISM::KernelDependencySolver::Default::UnexpectedParenthesisText)
                    end
                elsif depth == 0
                    if matchesKconfigOperator(conditions: conditions, operator: operator, index: index)
                        return index
                    end
                end

                index += 1
            end

            unless depth == 0
                raise ArgumentError.new(ISM::KernelDependencySolver::Default::UnbalancedParenthesesText)
            end

            if quoted
                raise ArgumentError.new(ISM::KernelDependencySolver::Default::UnterminatedStringText)
            end

            nil
        end

        # Checks for the exact operator at the given character position.
        # Example: matchesKconfigOperator("A >= B", ">", 2) returns false.
        private def self.matchesKconfigOperator(conditions : String, operator : String, index : Int32) : Bool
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

        # Reads .config text from the supplied path.
        # Example: readKernelConfiguration(configPath: ".config") loads the current file.
        def self.readKernelConfiguration(configPath : String) : String
            return File.read(configPath)
        end

        # Reads Boolean and tristate settings from .config text.
        # Example: "CONFIG_USB=m" becomes a setting named USB with value Module.
        def self.readKconfigTristates(configText : String) : Hash(String, Default::KconfigTristate)
            settings = Hash(String, Default::KconfigTristate).new
            configText.each_line do |line|
                if match = Default::KconfigPatterns::EnabledSetting.match(line.strip)
                    settings[match[1]] = Default::KconfigTristate.fromConfig(value: match[2])
                elsif match = Default::KconfigPatterns::DisabledSetting.match(line.strip)
                    settings[match[1]] = Default::KconfigTristate::No
                end
            end

            settings
        end

        class KconfigCondition
            # Computes the dependency value from the current settings.
            # Example: USB=m and PCI=y make USB && PCI evaluate to Module.
            def evaluate(settings : Hash(String, Default::KconfigTristate)) : Default::KconfigTristate
                case operator
                when "VALUE"
                    if constant = tristateConstant
                        constant
                    else
                        unless value.matches?(Default::KconfigPatterns::SymbolName)
                            raise ArgumentError.new((ISM::KernelDependencySolver::Default::ExpectedABooleanOrTristateSymbolText % {value}))
                        end

                        settings.fetch(value, Default::KconfigTristate::No)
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
                        return Default::KconfigTristate::Yes
                    end

                    return Default::KconfigTristate::No
                else
                    raise ArgumentError.new((ISM::KernelDependencySolver::Default::UnsupportedKconfigComparisonText % {self}))
                end
            end

            # Bounds the possible tristate values while some symbols are still unassigned.
            # Example: GATE && HIDDEN can only be n when HIDDEN=n, regardless of GATE.
            def possibleValues(settings : Hash(String, Default::KconfigTristate)) : Tuple(Default::KconfigTristate, Default::KconfigTristate)
                case operator
                when "VALUE"
                    known = tristateConstant || settings[value]?
                    if known
                        return {known, known}
                    end
                when "!"
                    minimum, maximum = children[0].possibleValues(settings: settings)
                    return {maximum.negate, minimum.negate}
                when "&&", "||"
                    leftMinimum, leftMaximum = children[0].possibleValues(settings: settings)
                    rightMinimum, rightMaximum = children[1].possibleValues(settings: settings)

                    if operator == "&&"
                        return { {leftMinimum, rightMinimum}.min_by { |state| state.rank },
                                {leftMaximum, rightMaximum}.min_by { |state| state.rank }}
                    end

                    return { {leftMinimum, rightMinimum}.max_by { |state| state.rank },
                            {leftMaximum, rightMaximum}.max_by { |state| state.rank }}
                end

                {Default::KconfigTristate::No, Default::KconfigTristate::Yes}
            end

            # Converts a literal n, m, or y. Symbol names return nil.
            # Example: the leaf "y" returns Yes, while the leaf "USB" returns nil.
            private def tristateConstant : Default::KconfigTristate?
                if {"n", "m", "y"}.includes?(value)
                    Default::KconfigTristate.fromConfig(value: value)
                end
            end


        end

        # A small catalog entry. A setting of n is allowed even if its dependency fails.
        struct KernelFeature

            getter name : String
            getter modular : Bool
            getter dependency : KconfigCondition

            def initialize(@name : String, @modular : Bool, @dependency : KconfigCondition)
            end

            # Parses a dependency and creates a feature catalog entry.
            # Example: KernelFeature.define("CAMERA", modular: true, dependsOn: "USB").
            def self.define(name : String, modular : Bool = false, dependsOn : String = "y") : self
                new(name: name, modular: modular, dependency: KernelDependencySolver.parseKconfigConditions(conditions: dependsOn))
            end

            def copy_with(name _name = @name, modular _modular = @modular, dependency _dependency = @dependency)
                return self.class.new(name: _name, modular: _modular, dependency: _dependency)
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
        # Example: solveKernelConfig(features, ["USB_CAMERA"], buildPreference: Default::KconfigTristate::Module)
        # tries USB_CAMERA=m before USB_CAMERA=y.
        # Example: pass configPath: ".config" to start from a generated kernel config.
        # Explicit preferred settings override the settings read from the file.
        def self.solveKernelConfig(features : Array(KernelFeature),
                              requested : Hash(String, Default::KconfigTristate) | Hash(String, Default::KconfigTristate?) | Array(String),
                              preferred : Hash(String, Default::KconfigTristate) = {} of String => Default::KconfigTristate,
                              buildPreference : Default::KconfigTristate? = nil,
                              configPath : String? = nil,
                              fixedSettings : Hash(String, Default::KconfigTristate) = {} of String => Default::KconfigTristate) : String?
            if buildPreference && buildPreference.no?
                raise ArgumentError.new(ISM::KernelDependencySolver::Default::BuildPreferenceMustBeModuleOrYesText)
            end

            baseline = ""

            if configPath
                baseline = readKernelConfiguration(configPath: configPath)
            end

            startingSettings = readKconfigTristates(configText: baseline).merge(preferred)
            targets = kernelTargets(requested: requested)
            dependencies = checkKernelCatalog(features: features, requested: targets, preferred: startingSettings.merge(fixedSettings))
            cycle = findKernelDependencyCycle(dependencies: dependencies)
            cycleNames = cycle.to_set
            ordered = features.sort_by do |feature|
                if cycleNames.includes?(feature.name)
                    0
                elsif targets.has_key?(feature.name)
                    1
                else
                    2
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
                unless cycle.empty?
                    message = Default::UnsatisfiedCycleText % {cycle.join(" -> ")}
                    raise Default::UnsatisfiedCycle.new(message)
                end

                return nil
            end

            renderKernelConfig(features: features, settings: settings, baseline: baseline)
        end

        # Converts requests to target settings. A nil target means either m or y.
        # Example: ["USB"] becomes a request to enable USB in either available form.
        private def self.kernelTargets(requested : Hash(String, Default::KconfigTristate) | Hash(String, Default::KconfigTristate?) | Array(String)) : Hash(String, Default::KconfigTristate?)
            targets = {} of String => Default::KconfigTristate?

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
        private def self.checkKernelCatalog(features : Array(KernelFeature),
                                       requested : Hash(String, Default::KconfigTristate?),
                                       preferred : Hash(String, Default::KconfigTristate)) : Array(Tuple(KernelFeature, Array(String)))
            names = features.map { |feature| feature.name }

            unless names.uniq == names
                raise ArgumentError.new(ISM::KernelDependencySolver::Default::DuplicateFeatureInCatalogText)
            end

            features.each do |feature|
                unless feature.name.matches?(Default::KconfigPatterns::SymbolName) && !{"n", "m", "y"}.includes?(feature.name)
                    raise ArgumentError.new((ISM::KernelDependencySolver::Default::InvalidFeatureNameText % {feature.name}))
                end

                if feature.name == "MODULES" && feature.modular
                    raise ArgumentError.new(ISM::KernelDependencySolver::Default::ModulesMustBeBooleanText)
                end
            end

            requested.each_key do |name|
                unless names.includes?(name)
                    raise ArgumentError.new((ISM::KernelDependencySolver::Default::UnknownRequestedFeatureText % {name}))
                end
            end

            features.map do |feature|
                refs = feature.dependency.referencedSymbols
                unknown = refs.reject { |symbol| names.includes?(symbol) || preferred.has_key?(symbol) }

                unless unknown.empty?
                    raise ArgumentError.new((ISM::KernelDependencySolver::Default::UnknownDependenciesForText % {feature.name, unknown.join(", ")}))
                end

                # Check the supported expression syntax even for features left disabled.
                feature.dependency.evaluate(settings: preferred)
                {feature, refs}
            end
        end

        # Finds a cycle among symbols the solver can change, using the current traversal path.
        # Example: A depends on B and B depends on A returns ["A", "B", "A"].
        private def self.findKernelDependencyCycle(dependencies : Array(Tuple(KernelFeature, Array(String)))) : Array(String)
            references = Hash(String, Array(String)).new

            dependencies.each do |feature, symbols|
                references[feature.name] = symbols
            end

            finished = Set(String).new

            references.each_key do |name|
                if finished.includes?(name)
                    next
                end

                cycle = traceKernelDependencyCycle(name: name, references: references, finished: finished)

                unless cycle.empty?
                    return cycle
                end
            end

            Array(String).new
        end

        # Visits one branch at a time and records each symbol's position on the active path.
        # Example: if C reaches a completed B, the shared reference does not form a cycle.
        private def self.traceKernelDependencyCycle(name : String, references : Hash(String, Array(String)),
                                                    finished : Set(String)) : Array(String)
            active = {name => 0}
            path = [name]
            offsets = [0]

            until path.empty?
                current = path.last
                symbols = references[current]
                offset = offsets.last

                if offset == symbols.size
                    finished.add(current)
                    active.delete(current)
                    path.pop
                    offsets.pop
                    next
                end

                offsets[-1] = offset + 1
                symbol = symbols[offset]

                if finished.includes?(symbol) || !references.has_key?(symbol)
                    next
                end

                position = active[symbol]?

                if position
                    return path[position..] + [symbol]
                end

                active[symbol] = path.size
                path << symbol
                offsets << 0
            end

            Array(String).new
        end

        # Keeps baseline lines outside the catalog and writes solved settings once.
        # Example: an existing CONFIG_LOCALVERSION string survives a PCI change.
        private def self.renderKernelConfig(features : Array(KernelFeature),
                                       settings : Hash(String, Default::KconfigTristate),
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
        private def self.keepBaselineLine(line : String, managed : Set(String)) : Bool
            text = line.strip
            match = Default::KconfigPatterns::ConfigAssignment.match(text) || Default::KconfigPatterns::DisabledSetting.match(text)

            if match
                return !managed.includes?(match[1])
            end

            true
        end

        # Tries each candidate for one feature, then recurses to the next feature.
        # Example: if PCI=y causes a conflict, the search can retry with PCI=n.
        private def self.assignKernelFeatures(
            ordered : Array(KernelFeature),
            dependencies : Array(Tuple(KernelFeature, Array(String))),
            requested : Hash(String, Default::KconfigTristate?),
            preferred : Hash(String, Default::KconfigTristate),
            buildPreference : Default::KconfigTristate?,
            settings : Hash(String, Default::KconfigTristate),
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
                preferred: preferred.fetch(feature.name, Default::KconfigTristate::No),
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
        private def self.featureCandidates(feature : KernelFeature, fixed : Default::KconfigTristate?,
                                      required : Bool, preferred : Default::KconfigTristate,
                                      buildPreference : Default::KconfigTristate?) : Array(Default::KconfigTristate)
            allowed = [Default::KconfigTristate::No, Default::KconfigTristate::Yes]

            if feature.modular
                allowed << Default::KconfigTristate::Module
            end

            if fixed
                if allowed.includes?(fixed)
                    return [fixed]
                end

                return [] of Default::KconfigTristate
            end

            if required
                allowed.delete(Default::KconfigTristate::No)
            end

            allowed.sort_by do |state|
                candidatePriority(state: state, preferred: preferred, buildPreference: buildPreference)
            end
        end

        # Orders candidates by the saved on/off setting and the preferred build mode.
        # Example: for a disabled tristate with a module preference, try n, m, then y.
        private def self.candidatePriority(state : Default::KconfigTristate, preferred : Default::KconfigTristate,
                                      buildPreference : Default::KconfigTristate?) : Int32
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

        # Rejects assignments when even the best possible dependency value is too low.
        # Example: USB_CAMERA=y fails if USB=m limits its dependency to m.
        private def self.dependenciesFit(dependencies : Array(Tuple(KernelFeature, Array(String))),
                                    settings : Hash(String, Default::KconfigTristate), complete : Bool) : Bool
            modules = settings["MODULES"]?
            dependencies.all? do |entry, refs|
                assigned = settings[entry.name]?

                if assigned.nil? || assigned.no?
                    next true
                end

                if assigned.module? && ((modules && modules.no?) || (modules.nil? && complete))
                    next false
                end

                if refs.all? { |symbol| settings.has_key?(symbol) }
                    limit = entry.dependency.evaluate(settings: settings)
                else
                    limit = entry.dependency.possibleValues(settings: settings)[1]
                end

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
