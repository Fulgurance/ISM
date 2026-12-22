module ISM
    module Option
        class Settings
            class Chroot
                class SetAnsiColor
                    module Default
                        Label = "ANSI color"

                        ShortText = "-sac"
                        LongText = "setansicolor"
                        Description = "Set the ANSI colour for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setansicolor [ansicolor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setansicolor \"1;32\""}

                    end
                end
            end
        end
    end
end
