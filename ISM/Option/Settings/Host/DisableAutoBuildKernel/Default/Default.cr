module ISM

    module Option

        class Settings

            class Host

                class DisableAutoBuildKernel

                    module Default

                        Label = "Kernel rebuilds"

                        ShortText = "-dabk"
                        LongText = "disableautobuildkernel"
                        Description = "Disable automatic kernel rebuilds when software requirements change for the host."
                        Usage = "#{CommandLine::Default::Name} settings host disableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host disableautobuildkernel"}

                    end
                end
            end
        end
    end
end
