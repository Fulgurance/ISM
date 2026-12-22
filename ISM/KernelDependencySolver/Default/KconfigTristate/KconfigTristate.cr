module ISM
    module KernelDependencySolver
        module Default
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
        end
    end
end
