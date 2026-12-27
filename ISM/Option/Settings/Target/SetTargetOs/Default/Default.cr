module ISM

    module Option

        class Settings

            class Target

                class SetTargetOs

                    module Default

                        Label = "Target OS"

                        ShortText = "-sto"
                        LongText = "settargetos"
                        Description = "Set the operating system for the target."
                        Usage = "#{CommandLine::Default::Name} settings target settargetos [targetos]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target settargetos linux"}

                    end
                end
            end
        end
    end
end
