module ISM
    module Option
        class Software
            class SelectDependency
                module Default
                    Status = "Selected"

                    ShortText = "-sd"
                    LongText = "selectdependency"
                    Description = "Select one of the mutually exclusive dependencies."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] selectdependency [dependencyname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software [softwarename] selectdependency [dependencyname]"}
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    SetText1 = "Enabling the dependency "
                    SetText2 = " for the software "
                    DependencyNoMatchFound1 = "No matching dependency named "
                    DependencyNoMatchFound2 = " found for the software "

                end
            end
        end
    end
end
