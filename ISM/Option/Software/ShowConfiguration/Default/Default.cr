module ISM
    module Option
        class Software
            class ShowConfiguration
                module Default
                    ShortText = "-shc"
                    LongText = "showconfiguration"
                    Description = "Display settings for the installed software."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] showconfiguration"
                    Examples = ["#{CommandLine::Default::Name} software Openssh showconfiguration"]
                end
            end
        end
    end
end
