module ISM
    module Option
        class Software
            class ShowConfigurationHistory
                module Default
                    ShortText = "-sch"
                    LongText = "showconfigurationhistory"
                    Description = "Show recorded configuration changes."
                    Usage = "#{CommandLine::Default::Name} software [optional software] showconfigurationhistory [all or keyword]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh showconfigurationhistory MaxAuthTries"]
                end
            end
        end
    end
end
