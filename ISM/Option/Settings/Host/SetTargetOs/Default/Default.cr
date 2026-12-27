module ISM

    module Option

        class Settings

            class Host

                class SetTargetOs

                    module Default

                        Label = "Target OS"

                        ShortText = "-sto"
                        LongText = "settargetos"
                        Description = "Set the operating system for the host."
                        Usage = "#{CommandLine::Default::Name} settings host settargetos [targetos]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host settargetos linux"}

                    end
                end
            end
        end
    end
end
