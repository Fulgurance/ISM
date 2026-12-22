module ISM
    module Option
        class Settings
            class Chroot
                class SetTargetVendor
                    module Default
                        Label = "Target vendor"

                        ShortText = "-stv"
                        LongText = "settargetvendor"
                        Description = "Set the target vendor for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot settargetvendor [targetvendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetvendor pc"}

                    end
                end
            end
        end
    end
end
