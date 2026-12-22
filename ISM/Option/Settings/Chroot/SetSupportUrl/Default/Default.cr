module ISM
    module Option
        class Settings
            class Chroot
                class SetSupportUrl
                    module Default
                        Label = "Support URL"

                        ShortText = "-ssu"
                        LongText = "setsupporturl"
                        Description = "Set the support URL for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setsupporturl [supporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setsupporturl https://example.org/support"}

                    end
                end
            end
        end
    end
end
