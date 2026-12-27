module ISM

    module Option

        class Settings

            class Host

                class SetSecurityPolicy

                    module Default

                        Label = "Security policy"

                        ShortText = "-sp"
                        LongText = "setsecuritypolicy"
                        Description = "Set the host security policy to permissive, interactive or strict."
                        Usage = "#{CommandLine::Default::Name} settings host setsecuritypolicy [policy]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setsecuritypolicy strict"}

                    end
                end
            end
        end
    end
end
