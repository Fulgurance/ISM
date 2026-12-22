module ISM
    module Option
        class Settings
            class Chroot
                class SetVariant
                    module Default
                        Label = "Variant"

                        ShortText = "-sva"
                        LongText = "setvariant"
                        Description = "Set the variant for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setvariant [variant]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setvariant Desktop"}

                    end
                end
            end
        end
    end
end
