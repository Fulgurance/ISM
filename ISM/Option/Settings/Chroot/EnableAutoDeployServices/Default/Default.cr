module ISM
    module Option
        class Settings
            class Chroot
                class EnableAutoDeployServices
                    module Default
                        Label = "Service deployment"

                        ShortText = "-eads"
                        LongText = "enableautodeployservices"
                        Description = "Enable automatic service deployment for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot enableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enableautodeployservices"}

                    end
                end
            end
        end
    end
end
