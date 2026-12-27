module ISM

    module Option

        class Settings

            class Host

                class EnableAutoBuildKernel

                    module Default

                        Label = "Kernel rebuilds"

                        ShortText = "-eabk"
                        LongText = "enableautobuildkernel"
                        Description = "Enable automatic kernel rebuilds when software requirements change for the host."
                        Usage = "#{CommandLine::Default::Name} settings host enableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host enableautobuildkernel"}

                    end
                end
            end
        end
    end
end
