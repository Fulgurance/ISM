module ISM
    module Option
        class Settings
            class System
                class EnableAutoBuildKernel
                    module Default
                        Label = "Kernel rebuilds"

                        ShortText = "-eabk"
                        LongText = "enableautobuildkernel"
                        Description = "Enable automatic kernel rebuilds when software requirements change for the system."
                        Usage = "#{CommandLine::Default::Name} settings system enableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system enableautobuildkernel"}

                    end
                end
            end
        end
    end
end
