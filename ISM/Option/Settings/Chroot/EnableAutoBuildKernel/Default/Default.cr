module ISM
    module Option
        class Settings
            class Chroot
                class EnableAutoBuildKernel
                    module Default
                        Label = "Kernel rebuilds"

                        ShortText = "-eabk"
                        LongText = "enableautobuildkernel"
                        Description = "Enable automatic kernel rebuilds when software requirements change for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot enableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enableautobuildkernel"}

                    end
                end
            end
        end
    end
end
