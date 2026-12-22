module ISM
    module Option
        class Settings
            class System
                class SetSecuritySeverity
                    module Default
                        Label = "Security severity"

                        ShortText = "-ss"
                        LongText = "setsecurityseverity"
                        Description = "Set the system security severity to low, medium, high or critical."
                        Usage = "#{CommandLine::Default::Name} settings system setsecurityseverity [severity]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setsecurityseverity high"}

                    end
                end
            end
        end
    end
end
