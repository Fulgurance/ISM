module ISM
    module Option
        class Settings
            class Chroot
                class SetCodeName
                    module Default
                        Label = "Code name"

                        ShortText = "-scn"
                        LongText = "setcodename"
                        Description = "Set the code name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setcodename [codename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setcodename Aurora"}

                    end
                end
            end
        end
    end
end
