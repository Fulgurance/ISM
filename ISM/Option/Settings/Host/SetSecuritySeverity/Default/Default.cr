module ISM

    module Option

        class Settings

            class Host

                class SetSecuritySeverity

                    module Default

                        Label = "Security severity"

                        ShortText = "-ss"
                        LongText = "setsecurityseverity"
                        Description = "Set the host security severity to low, medium, high or critical."
                        Usage = "#{CommandLine::Default::Name} settings host setsecurityseverity [severity]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setsecurityseverity high"}

                    end
                end
            end
        end
    end
end
