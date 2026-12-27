module ISM

    module Option

        class Settings

            class Target

                class DisableAutoDeployServices

                    module Default

                        Label = "Service deployment"

                        ShortText = "-dads"
                        LongText = "disableautodeployservices"
                        Description = "Disable automatic service deployment for the target."
                        Usage = "#{CommandLine::Default::Name} settings target disableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target disableautodeployservices"}

                    end
                end
            end
        end
    end
end
