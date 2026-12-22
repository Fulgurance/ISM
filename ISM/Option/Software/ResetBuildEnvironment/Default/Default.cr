module ISM
    module Option
        class Software
            class ResetBuildEnvironment
                module Default
                    Heading = "Build environment"
                    Status = "Automatic"
                    Label = "Overrides"

                    ShortText = "-rbe"
                    LongText = "resetbuildenvironment"
                    Description = "Clear all build variables at the selected scope."
                    Usage = "#{CommandLine::Default::Name} software [name] resetbuildenvironment"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python resetbuildenvironment"}

                end
            end
        end
    end
end
