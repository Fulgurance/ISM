module ISM
    module Option
        class Software
            class DisableOption
                module Default
                    Status = "Disabled"

                    ShortText = "-do"
                    LongText = "disableoption"
                    Description = "Disable a software option."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] disableoption [optionname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python disableoption Sqlite"}
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    SetText1 = "Disabling the option "
                    SetText2 = " for the software "
                    OptionNoMatchFound1 = "No matching option named "
                    OptionNoMatchFound2 = " found for the software "

                end
            end
        end
    end
end
