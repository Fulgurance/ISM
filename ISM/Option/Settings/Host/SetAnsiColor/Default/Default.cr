module ISM

    module Option

        class Settings

            class Host

                class SetAnsiColor

                    module Default

                        Label = "ANSI color"

                        ShortText = "-sac"
                        LongText = "setansicolor"
                        Description = "Set the ANSI colour for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setansicolor [ansicolor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setansicolor \"1;32\""}

                    end
                end
            end
        end
    end
end
