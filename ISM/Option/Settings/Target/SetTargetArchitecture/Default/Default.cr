module ISM

    module Option

        class Settings

            class Target

                class SetTargetArchitecture

                    module Default

                        Label = "Target architecture"

                        ShortText = "-star"
                        LongText = "settargetarchitecture"
                        Description = "Set the architecture for the target."
                        Usage = "#{CommandLine::Default::Name} settings target settargetarchitecture [targetarchitecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target settargetarchitecture x86_64"}

                    end
                end
            end
        end
    end
end
