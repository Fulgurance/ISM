module ISM
    module Option
        class Settings
            class Chroot
                class DisableAutoDeployServices
                    module Default
                        Label = "Service deployment"

                        ShortText = "-dads"
                        LongText = "disableautodeployservices"
                        Description = "Disable automatic service deployment for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot disableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disableautodeployservices"}

                    end
                end
            end
        end
    end
end
