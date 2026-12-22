module ISM
    module Option
        class Software
            class SearchConfiguration
                module Default
                    ShortText = "-sec"
                    LongText = "searchconfiguration"
                    Description = "Find configuration by software, file, keyword or description."
                    Usage = "#{CommandLine::Default::Name} software [optional software] searchconfiguration [query]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh searchconfiguration MaxAuthTries"]
                end
            end
        end
    end
end
