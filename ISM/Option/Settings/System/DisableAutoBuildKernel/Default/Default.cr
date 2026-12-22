module ISM
    module Option
        class Settings
            class System
                class DisableAutoBuildKernel
                    module Default
                        Label = "Kernel rebuilds"

                        ShortText = "-dabk"
                        LongText = "disableautobuildkernel"
                        Description = "Disable automatic kernel rebuilds when software requirements change for the system."
                        Usage = "#{CommandLine::Default::Name} settings system disableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system disableautobuildkernel"}

                    end
                end
            end
        end
    end
end
