module ISM
    class Software
        class Information
            class OptionGroup
                module Default

                    Unlimited = "unlimited"
                    InvalidGroup = "Invalid option group in %s at line %d. Check its fields, limits and option names."
                    MissingSelection = "%s requires an explicit selection for %s. Choose from %s."
                    InvalidSelection = "%s requires between %d and %s options in the %s group. Selected %d."
                    Header = "    name: "
                    Fallback = "    default:"
                    Minimum = "    minimum: "
                    Maximum = "    maximum: "
                    Members = "    options:"
                    Member = "        "
                    Number = /\A[0-9]+\z/

                end
            end
        end
    end
end
