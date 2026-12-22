module ISM
    module Option
        class Software
            class EnableOption
                module Default
                    Status = "Enabled"

                    ShortText = "-eo"
                    LongText = "enableoption"
                    Description = "Enable a software option."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] enableoption [optionname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python enableoption Sqlite"}
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    SetText1 = "Enabling the option "
                    SetText2 = " for the software "
                    OptionNoMatchFound1 = "No matching option named "
                    OptionNoMatchFound2 = " found for the software "

                end
            end
        end
    end
end
