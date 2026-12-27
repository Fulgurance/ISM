module ISM

    module Option

        class Settings

            class Target

                class EnableAutoBuildKernel

                    module Default

                        Label = "Kernel rebuilds"

                        ShortText = "-eabk"
                        LongText = "enableautobuildkernel"
                        Description = "Enable automatic kernel rebuilds when software requirements change for the target."
                        Usage = "#{CommandLine::Default::Name} settings target enableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target enableautobuildkernel"}

                    end
                end
            end
        end
    end
end
