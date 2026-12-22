module ISM
    module Option
        class Settings
            class Chroot
                class SetVariantId
                    module Default
                        Label = "Variant ID"

                        ShortText = "-svai"
                        LongText = "setvariantid"
                        Description = "Set the variant ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setvariantid [variantid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setvariantid desktop"}

                    end
                end
            end
        end
    end
end
