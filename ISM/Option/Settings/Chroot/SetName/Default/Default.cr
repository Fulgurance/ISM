module ISM
    module Option
        class Settings
            class Chroot
                class SetName
                    module Default
                        Label = "Name"

                        ShortText = "-sn"
                        LongText = "setname"
                        Description = "Set the name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setname [name]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setname MyLinux"}

                    end
                end
            end
        end
    end
end
