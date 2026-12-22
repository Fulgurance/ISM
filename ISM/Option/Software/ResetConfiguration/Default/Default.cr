module ISM
    module Option
        class Software
            class ResetConfiguration
                module Default
                    ShortText = "-rsc"
                    LongText = "resetconfiguration"
                    Description = "Restore the declared default or remove the explicit setting."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] resetconfiguration [keyword]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh resetconfiguration MaxAuthTries"]
                end
            end
        end
    end
end
