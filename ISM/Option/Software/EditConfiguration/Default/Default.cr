module ISM
    module Option
        class Software
            class EditConfiguration
                module Default
                    ShortText = "-edc"
                    LongText = "editconfiguration"
                    Description = "Edit multiple settings interactively and review them before saving."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] editconfiguration"
                    Examples = ["#{CommandLine::Default::Name} software Openssh editconfiguration"]
                end
            end
        end
    end
end
