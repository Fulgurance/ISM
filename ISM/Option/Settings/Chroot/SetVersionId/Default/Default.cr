module ISM
    module Option
        class Settings
            class Chroot
                class SetVersionId
                    module Default
                        Label = "Version ID"

                        ShortText = "-svi"
                        LongText = "setversionid"
                        Description = "Set the version ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setversionid [versionid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setversionid 1.0"}

                    end
                end
            end
        end
    end
end
