module ISM

    module Option

        class Settings

            class Host

                class SetArchitecture

                    module Default

                        Label = "Architecture"

                        ShortText = "-sar"
                        LongText = "setarchitecture"
                        Description = "Set the architecture for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setarchitecture [architecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setarchitecture x86_64"}

                    end
                end
            end
        end
    end
end
