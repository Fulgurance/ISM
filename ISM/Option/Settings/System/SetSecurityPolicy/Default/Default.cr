module ISM
    module Option
        class Settings
            class System
                class SetSecurityPolicy
                    module Default
                        Label = "Security policy"

                        ShortText = "-sp"
                        LongText = "setsecuritypolicy"
                        Description = "Set the system security policy to disabled, permissive, interactive or strict."
                        Usage = "#{CommandLine::Default::Name} settings system setsecuritypolicy [policy]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setsecuritypolicy strict"}

                    end
                end
            end
        end
    end
end
