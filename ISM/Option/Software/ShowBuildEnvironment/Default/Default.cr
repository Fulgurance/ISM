module ISM
    module Option
        class Software
            class ShowBuildEnvironment
                module Default

                    ShortText = "-sbe"
                    LongText = "showbuildenvironment"
                    Description = "Show build variables and where each value comes from."
                    Usage = "#{CommandLine::Default::Name} software [name] showbuildenvironment"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python showbuildenvironment"}

                end
            end
        end
    end
end
