module ISM

    module Option

        class Settings

            class Target

                class SetArchitecture

                    module Default

                        Label = "Architecture"

                        ShortText = "-sar"
                        LongText = "setarchitecture"
                        Description = "Set the architecture for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setarchitecture [architecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setarchitecture x86_64"}

                    end
                end
            end
        end
    end
end
