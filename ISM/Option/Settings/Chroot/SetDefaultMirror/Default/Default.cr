module ISM
    module Option
        class Settings
            class Chroot
                class SetDefaultMirror
                    module Default
                        Label = "Default mirror"

                        ShortText = "-sdm"
                        LongText = "setdefaultmirror"
                        Description = "Set the mirror name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setdefaultmirror [mirror]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setdefaultmirror Uk"}

                    end
                end
            end
        end
    end
end
