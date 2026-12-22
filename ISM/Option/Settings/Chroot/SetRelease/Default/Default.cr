module ISM
    module Option
        class Settings
            class Chroot
                class SetRelease
                    module Default
                        Label = "Release"

                        ShortText = "-sr"
                        LongText = "setrelease"
                        Description = "Set the release for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setrelease [release]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setrelease 1"}

                    end
                end
            end
        end
    end
end
