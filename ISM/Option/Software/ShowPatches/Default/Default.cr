module ISM
    module Option
        class Software
            class ShowPatches
                module Default

                    ShortText = "-sp"
                    LongText = "showpatches"
                    Description = "Show patch details and installation records. A name alone selects the latest available version."
                    Usage = "#{CommandLine::Default::Name} software showpatches [softwarename]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software showpatches Python",
                        "#{CommandLine::Default::Name} software showpatches Python-3.13.0"
                    }
                    Unknown = "No software matches %s."
                    Failure = "Cannot read patches for %s. %s"

                end
            end
        end
    end
end
