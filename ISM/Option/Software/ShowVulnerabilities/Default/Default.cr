module ISM
    module Option
        class Software
            class ShowVulnerabilities
                module Default

                    ShortText = "-sv"
                    LongText = "showvulnerabilities"
                    Description = "Show advisories for a software name or version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] showvulnerabilities"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python-3.13.0 showvulnerabilities"}

                end
            end
        end
    end
end
