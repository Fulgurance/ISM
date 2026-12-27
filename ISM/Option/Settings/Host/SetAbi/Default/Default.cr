module ISM

    module Option

        class Settings

            class Host

                class SetAbi

                    module Default

                        Label = "ABI"

                        ShortText = "-sa"
                        LongText = "setabi"
                        Description = "Set the ABI for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setabi [abi]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setabi gnu"}

                    end
                end
            end
        end
    end
end
