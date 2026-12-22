module ISM
    module KernelDependencySolver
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
    end
end
