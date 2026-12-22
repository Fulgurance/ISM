module ISM
    module Option
        class Settings
            class System
                class DisableAutoDeployServices
                    module Default
                        Label = "Service deployment"

                        ShortText = "-dads"
                        LongText = "disableautodeployservices"
                        Description = "Disable automatic service deployment for the system."
                        Usage = "#{CommandLine::Default::Name} settings system disableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system disableautodeployservices"}

                    end
                end
            end
        end
    end
end
