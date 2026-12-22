module ISM
    module Option
        class Settings
            class Chroot
                class SetBuildId
                    module Default
                        Label = "Build ID"

                        ShortText = "-sbi"
                        LongText = "setbuildid"
                        Description = "Set the build ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbuildid [buildid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbuildid 20261215"}

                    end
                end
            end
        end
    end
end
