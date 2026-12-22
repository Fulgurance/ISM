module ISM
    module Option
        class Settings
            class System
                class SetAnsiColor
                    module Default
                        Label = "ANSI color"

                        ShortText = "-sac"
                        LongText = "setansicolor"
                        Description = "Set the ANSI colour for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setansicolor [ansicolor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setansicolor \"1;32\""}

                    end
                end
            end
        end
    end
end
