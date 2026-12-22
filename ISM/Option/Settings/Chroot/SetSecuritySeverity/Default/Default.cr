module ISM
    module Option
        class Settings
            class Chroot
                class SetSecuritySeverity
                    module Default
                        Label = "Security severity"

                        ShortText = "-ss"
                        LongText = "setsecurityseverity"
                        Description = "Set the chroot security severity to low, medium, high or critical."
                        Usage = "#{CommandLine::Default::Name} settings chroot setsecurityseverity [severity]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setsecurityseverity high"}

                    end
                end
            end
        end
    end
end
