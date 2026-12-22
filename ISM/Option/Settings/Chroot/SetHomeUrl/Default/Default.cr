module ISM
    module Option
        class Settings
            class Chroot
                class SetHomeUrl
                    module Default
                        Label = "Home URL"

                        ShortText = "-shu"
                        LongText = "sethomeurl"
                        Description = "Set the home URL for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot sethomeurl [homeurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot sethomeurl https://example.org"}

                    end
                end
            end
        end
    end
end
