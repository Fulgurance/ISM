module ISM
    module Option
        class Settings
            class Chroot
                class SetId
                    module Default
                        Label = "ID"

                        ShortText = "-si"
                        LongText = "setid"
                        Description = "Set the ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setid [id]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setid mylinux"}

                    end
                end
            end
        end
    end
end
