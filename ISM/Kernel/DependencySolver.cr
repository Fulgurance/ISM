require "set"

module ISM

    module KernelDependencySolver

        module Default

            UnresolvedScalar = "UNRESOLVED_SCALAR"
            UnresolvedScalarReference = "<unresolved scalar>"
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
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
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads .config text from the supplied path.
        # Example: readKernelConfiguration(configPath: ".config") loads the current file.
        def self.readKernelConfiguration(configPath : String) : String
            return File.read(configPath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        class KconfigCondition
            # Computes the dependency value from the current settings.
            # Example: USB=m and PCI=y make USB && PCI evaluate to Module.
            def evaluate(settings : Hash(String, Default::KconfigTristate)) : Default::KconfigTristate
                case operator
                when Default::UnresolvedScalar
                    return Default::KconfigTristate::No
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
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolves comparisons of known scalar values before searching tristate settings.
            # Example: CMDLINE = "" is true when the candidate explicitly contains an empty string.
            def specializeScalarConditions(settings : Hash(String, String), scalarNames : Set(String)) : KconfigCondition
                if {"=", "!=", "<", ">", "<=", ">="}.includes?(operator)
                    left = children[0].scalarOperand(settings: settings)
                    right = children[1].scalarOperand(settings: settings)

                    if left && right
                        return KconfigCondition.new(operator: "VALUE", value: scalarComparison(left: left, right: right) ? "y" : "n")
                    end

                    if children.any? { |child| scalarNames.includes?(child.value) || !child.scalarOperand(settings: settings).nil? }
                        return KconfigCondition.new(operator: Default::UnresolvedScalar)
                    end
                end

                if children.empty?
                    return self
                end

                specialized = children.map { |child| child.specializeScalarConditions(settings: settings, scalarNames: scalarNames) }
                return KconfigCondition.new(operator: operator, value: value, children: specialized)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Retrieves a scalar symbol's candidate value or an inline scalar literal.
            protected def scalarOperand(settings : Hash(String, String)) : String?
                if operator == "VALUE"
                    if value.starts_with?('"') || KernelConfiguration::Default::Patterns::Number.matches?(value)
                        return value
                    end

                    return settings[value]?
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Applies the comparison using numeric order for numbers and lexical order for strings.
            private def scalarComparison(left : String, right : String) : Bool
                leftNumber = scalarNumber(value: left)
                rightNumber = scalarNumber(value: right)
                order = scalarText(value: left) <=> scalarText(value: right)

                if leftNumber && rightNumber
                    order = leftNumber <=> rightNumber
                end

                case operator
                when "="
                    return order == 0
                when "!="
                    return order != 0
                when "<"
                    return order < 0
                when ">"
                    return order > 0
                when "<="
                    return order <= 0
                else
                    return order >= 0
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Compares the content of quoted literals without their .config escaping.
            private def scalarText(value : String) : String
                if value.starts_with?('"') && value.ends_with?('"')
                    return value[1...-1].gsub(/\\(["\\])/, "\\1")
                end

                return value
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Parses the two number spellings accepted by Kconfig.
            private def scalarNumber(value : String) : Int128?
                if value.downcase.starts_with?("0x")
                    return value[2..].to_i128?(base: 16)
                end

                return value.to_i128?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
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
                when "=", "!="
                    leftMinimum, leftMaximum = children[0].possibleValues(settings: settings)
                    rightMinimum, rightMaximum = children[1].possibleValues(settings: settings)
                    same = leftMinimum == leftMaximum && rightMinimum == rightMaximum && leftMinimum == rightMinimum
                    disjoint = leftMaximum.rank < rightMinimum.rank || rightMaximum.rank < leftMinimum.rank

                    if same || disjoint
                        if same == (operator == "=")
                            return {Default::KconfigTristate::Yes, Default::KconfigTristate::Yes}
                        end

                        return {Default::KconfigTristate::No, Default::KconfigTristate::No}
                    end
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
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Converts a literal n, m, or y. Symbol names return nil.
            # Example: the leaf "y" returns Yes, while the leaf "USB" returns nil.
            private def tristateConstant : Default::KconfigTristate?
                if {"n", "m", "y"}.includes?(value)
                    Default::KconfigTristate.fromConfig(value: value)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end


        end

        # A small catalog entry. A setting of n is allowed even if its dependency fails.
        struct KernelFeature

            getter name : String
            getter modular : Bool
            getter dependency : KconfigCondition
            getter exactValue : String?

            def initialize(@name : String, @modular : Bool, @dependency : KconfigCondition, @exactValue : String? = nil)
            end

            # Parses a dependency and creates a feature catalog entry.
            # Example: KernelFeature.define("CAMERA", modular: true, dependsOn: "USB").
            def self.define(name : String, modular : Bool = false, dependsOn : String = "y") : self
                new(name: name, modular: modular, dependency: KernelDependencySolver.parseKconfigConditions(conditions: dependsOn))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def copy_with(name _name = @name, modular _modular = @modular, dependency _dependency = @dependency, exactValue _exactValue = @exactValue)
                return self.class.new(name: _name, modular: _modular, dependency: _dependency, exactValue: _exactValue)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        class KconfigCondition
            # Lists distinct symbols that must be assigned before evaluating the tree.
            # Example: USB && (USB || y) returns ["USB"].
            def referencedSymbols : Array(String)
                if operator == Default::UnresolvedScalar
                    return [Default::UnresolvedScalarReference]
                end

                if operator == "VALUE"
                    if tristateConstant
                        [] of String
                    else
                        [value]
                    end
                else
                    children.flat_map { |condition| condition.referencedSymbols }.uniq
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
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
                              fixedSettings : Hash(String, Default::KconfigTristate) = {} of String => Default::KconfigTristate,
                              deferredSettings : Set(String) = Set(String).new,
                              progress : Proc(String, Default::KconfigTristate, Nil)? = nil,
                              accept : Proc(String, Bool)? = nil) : String?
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
            domains = Hash(String, Array(Default::KconfigTristate)).new

            features.each do |feature|
                domains[feature.name] = featureCandidates(
                    feature: feature,
                    fixed: targets[feature.name]?,
                    required: targets.has_key?(feature.name),
                    preferred: startingSettings.fetch(feature.name, Default::KconfigTristate::No),
                    buildPreference: buildPreference)
            end

            known = fixedSettings.reject { |name, state| deferredSettings.includes?(name) }
            return searchKernelAssignments(domains: domains, dependencies: dependencies, fixed: known,
                                           features: features, baseline: baseline, progress: progress, accept: accept)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
                unknown = refs.reject { |symbol| symbol == Default::UnresolvedScalarReference || names.includes?(symbol) || preferred.has_key?(symbol) }

                unless unknown.empty?
                    raise ArgumentError.new((ISM::KernelDependencySolver::Default::UnknownDependenciesForText % {feature.name, unknown.join(", ")}))
                end

                # Check the supported expression syntax even for features left disabled.
                feature.dependency.evaluate(settings: preferred)
                {feature, refs}
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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

                    exactValue = feature.exactValue

                    if exactValue
                        io.puts "CONFIG_#{feature.name}=#{exactValue}"
                    elsif state.no?
                        io.puts "# CONFIG_#{feature.name} is not set"
                    else
                        io.puts "CONFIG_#{feature.name}=#{state.toConfig}"
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Tries remaining values after propagating constraints through the current domains.
        # Example: two values for USB create two disjoint branches, visited once each.
        private def self.searchKernelAssignments(domains : Hash(String, Array(Default::KconfigTristate)),
                                                 dependencies : Array(Tuple(KernelFeature, Array(String))),
                                                 fixed : Hash(String, Default::KconfigTristate),
                                                 features : Array(KernelFeature), baseline : String,
                                                 progress : Proc(String, Default::KconfigTristate, Nil)?, accept : Proc(String, Bool)?) : String?
            settings = propagateKernelDomains(domains: domains, dependencies: dependencies, fixed: fixed, progress: progress)

            if !settings
                return nil
            end

            branch = domains.reject { |name, values| values.size == 1 }.min_by? { |name, values| values.size }

            if !branch
                candidate = renderKernelConfig(features: features, settings: settings, baseline: baseline)

                if !accept || accept.call(candidate)
                    return candidate
                end

                return nil
            end

            name, values = branch

            values.each do |state|
                branchDomains = domains.dup
                branchDomains[name] = [state]
                solution = searchKernelAssignments(domains: branchDomains, dependencies: dependencies, fixed: fixed,
                                                  features: features, baseline: baseline, progress: progress, accept: accept)

                if solution
                    return solution
                end
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Removes values that cannot satisfy constraints with the current single-value assignments.
        # Example: a required FB_EFI rules out FB=m when its prompt requires FB=y.
        private def self.propagateKernelDomains(domains : Hash(String, Array(Default::KconfigTristate)),
                                                dependencies : Array(Tuple(KernelFeature, Array(String))),
                                                fixed : Hash(String, Default::KconfigTristate),
                                                progress : Proc(String, Default::KconfigTristate, Nil)?) : Hash(String, Default::KconfigTristate)?
            settings = fixed.dup

            domains.each do |name, values|
                if values.empty?
                    return nil
                end

                if values.size == 1
                    settings[name] = values.first
                end
            end

            loop do
                complete = domains.all? { |name, values| values.size == 1 }

                if !dependenciesFit(dependencies: dependencies, settings: settings, complete: complete)
                    return nil
                end

                changed = false

                domains.each do |name, values|
                    if values.size == 1
                        next
                    end

                    allowed = values.select do |state|
                        if progress
                            progress.call(name, state)
                        end

                        settings[name] = state
                        dependenciesFit(dependencies: dependencies, settings: settings, complete: false)
                    end
                    settings.delete(name)

                    if allowed.empty?
                        return nil
                    end

                    if allowed.size < values.size
                        domains[name] = allowed
                        changed = true

                        if allowed.size == 1
                            settings[name] = allowed.first
                        end
                    end
                end

                if !changed
                    return settings
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
