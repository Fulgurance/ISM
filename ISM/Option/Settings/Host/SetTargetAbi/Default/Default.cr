module ISM

    module Option

        class Settings

            class Host

                class SetTargetAbi

                    module Default

                        Label = "Target ABI"

                        ShortText = "-sta"
                        LongText = "settargetabi"
                        Description = "Set the ABI for the host."
                        Usage = "#{CommandLine::Default::Name} settings host settargetabi [targetabi]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host settargetabi gnu"}

                    end
                end
            end
        end
    end
end
