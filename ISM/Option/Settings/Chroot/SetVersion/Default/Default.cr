module ISM
    module Option
        class Settings
            class Chroot
                class SetVersion
                    module Default
                        Label = "Version"

                        ShortText = "-sv"
                        LongText = "setversion"
                        Description = "Set the version for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setversion [version]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setversion 1.0"}

                    end
                end
            end
        end
    end
end
