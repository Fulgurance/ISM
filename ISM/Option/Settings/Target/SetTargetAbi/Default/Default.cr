module ISM

    module Option

        class Settings

            class Target

                class SetTargetAbi

                    module Default

                        Label = "Target ABI"

                        ShortText = "-sta"
                        LongText = "settargetabi"
                        Description = "Set the ABI for the target."
                        Usage = "#{CommandLine::Default::Name} settings target settargetabi [targetabi]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target settargetabi gnu"}

                    end
                end
            end
        end
    end
end
