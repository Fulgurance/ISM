module ISM

    module Option

        class Settings

            class Target

                class SetAbi

                    module Default

                        Label = "ABI"

                        ShortText = "-sa"
                        LongText = "setabi"
                        Description = "Set the ABI for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setabi [abi]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setabi gnu"}

                    end
                end
            end
        end
    end
end
