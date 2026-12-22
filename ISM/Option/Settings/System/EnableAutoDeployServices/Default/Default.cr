module ISM
    module Option
        class Settings
            class System
                class EnableAutoDeployServices
                    module Default
                        Label = "Service deployment"

                        ShortText = "-eads"
                        LongText = "enableautodeployservices"
                        Description = "Enable automatic service deployment for the system."
                        Usage = "#{CommandLine::Default::Name} settings system enableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system enableautodeployservices"}

                    end
                end
            end
        end
    end
end
