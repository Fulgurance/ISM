module ISM

    module Option

        class Settings

            class Host

                class DisableAutoDeployServices

                    module Default

                        Label = "Service deployment"

                        ShortText = "-dads"
                        LongText = "disableautodeployservices"
                        Description = "Disable automatic service deployment for the host."
                        Usage = "#{CommandLine::Default::Name} settings host disableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host disableautodeployservices"}

                    end
                end
            end
        end
    end
end
