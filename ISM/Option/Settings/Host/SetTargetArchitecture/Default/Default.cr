module ISM

    module Option

        class Settings

            class Host

                class SetTargetArchitecture

                    module Default

                        Label = "Target architecture"

                        ShortText = "-star"
                        LongText = "settargetarchitecture"
                        Description = "Set the architecture for the host."
                        Usage = "#{CommandLine::Default::Name} settings host settargetarchitecture [targetarchitecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host settargetarchitecture x86_64"}

                    end
                end
            end
        end
    end
end
