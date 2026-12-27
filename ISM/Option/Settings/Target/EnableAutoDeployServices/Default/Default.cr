module ISM

    module Option

        class Settings

            class Target

                class EnableAutoDeployServices

                    module Default

                        Label = "Service deployment"

                        ShortText = "-eads"
                        LongText = "enableautodeployservices"
                        Description = "Enable automatic service deployment for the target."
                        Usage = "#{CommandLine::Default::Name} settings target enableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target enableautodeployservices"}

                    end
                end
            end
        end
    end
end
