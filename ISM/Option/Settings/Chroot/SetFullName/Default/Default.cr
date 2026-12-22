module ISM
    module Option
        class Settings
            class Chroot
                class SetFullName
                    module Default
                        Label = "Full name"

                        ShortText = "-sfn"
                        LongText = "setfullname"
                        Description = "Set the full name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setfullname [fullname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setfullname \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
