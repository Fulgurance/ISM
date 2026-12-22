module ISM
    module Option
        class Settings
            class Chroot
                class DisableAutoBuildKernel
                    module Default
                        Label = "Kernel rebuilds"

                        ShortText = "-dabk"
                        LongText = "disableautobuildkernel"
                        Description = "Disable automatic kernel rebuilds when software requirements change for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot disableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disableautobuildkernel"}

                    end
                end
            end
        end
    end
end
