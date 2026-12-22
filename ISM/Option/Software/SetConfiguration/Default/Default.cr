module ISM
    module Option
        class Software
            class SetConfiguration
                module Default
                    ShortText = "-stc"
                    LongText = "setconfiguration"
                    Description = "Set a validated value. Omit the value to enter it interactively. Secrets require hidden input."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] setconfiguration [keyword] [value]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh setconfiguration MaxAuthTries 5"]
                end
            end
        end
    end
end
