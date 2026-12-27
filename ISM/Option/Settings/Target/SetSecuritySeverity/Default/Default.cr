module ISM

    module Option

        class Settings

            class Target

                class SetSecuritySeverity

                    module Default

                        Label = "Security severity"

                        ShortText = "-ss"
                        LongText = "setsecurityseverity"
                        Description = "Set the target security severity to low, medium, high or critical."
                        Usage = "#{CommandLine::Default::Name} settings target setsecurityseverity [severity]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setsecurityseverity high"}

                    end
                end
            end
        end
    end
end
