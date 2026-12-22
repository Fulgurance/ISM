module ISM
    module Option
        class Software
            class ShowSecurityMap
                module Default

                    ShortText = "-ssm"
                    LongText = "showsecuritymap"
                    Description = "Display the security map for a software name or version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] showsecuritymap"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Python showsecuritymap",
                        "#{CommandLine::Default::Name} software Python-3.13.0 showsecuritymap"
                    }
                    UnknownSoftware = "No software matches %s."
                    MissingMap = "No security map is available for %s."
                    ReadFailure = "Could not display the security map for %s. %s"

                end
            end
        end
    end
end
