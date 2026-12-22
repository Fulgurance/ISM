module ISM
    module Option
        class Settings
            class Chroot
                class SetCpeName
                    module Default
                        Label = "CPE name"

                        ShortText = "-scpe"
                        LongText = "setcpename"
                        Description = "Set the CPE name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setcpename [cpename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setcpename cpe:/o:example:mylinux:1.0"}

                    end
                end
            end
        end
    end
end
