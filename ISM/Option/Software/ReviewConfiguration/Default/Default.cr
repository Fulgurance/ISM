module ISM
    module Option
        class Software
            class ReviewConfiguration
                module Default
                    ShortText = "-rc"
                    LongText = "reviewconfiguration"
                    Description = "Acknowledge a change without modifying the configuration."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] reviewconfiguration [keyword]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh reviewconfiguration MaxAuthTries"]
                end
            end
        end
    end
end
