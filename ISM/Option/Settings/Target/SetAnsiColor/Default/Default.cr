module ISM

    module Option

        class Settings

            class Target

                class SetAnsiColor

                    module Default

                        Label = "ANSI color"

                        ShortText = "-sac"
                        LongText = "setansicolor"
                        Description = "Set the ANSI colour for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setansicolor [ansicolor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setansicolor \"1;32\""}

                    end
                end
            end
        end
    end
end
