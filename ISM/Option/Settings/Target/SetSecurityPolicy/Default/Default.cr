module ISM

    module Option

        class Settings

            class Target

                class SetSecurityPolicy

                    module Default

                        Label = "Security policy"

                        ShortText = "-sp"
                        LongText = "setsecuritypolicy"
                        Description = "Set the target security policy to permissive, interactive or strict."
                        Usage = "#{CommandLine::Default::Name} settings target setsecuritypolicy [policy]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setsecuritypolicy strict"}

                    end
                end
            end
        end
    end
end
