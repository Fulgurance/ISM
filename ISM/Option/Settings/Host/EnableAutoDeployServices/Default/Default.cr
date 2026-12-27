module ISM

    module Option

        class Settings

            class Host

                class EnableAutoDeployServices

                    module Default

                        Label = "Service deployment"

                        ShortText = "-eads"
                        LongText = "enableautodeployservices"
                        Description = "Enable automatic service deployment for the host."
                        Usage = "#{CommandLine::Default::Name} settings host enableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host enableautodeployservices"}

                    end
                end
            end
        end
    end
end
