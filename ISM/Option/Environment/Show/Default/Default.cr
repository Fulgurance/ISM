module ISM
    module Option
        class Environment
            class Show
                module Default
                    ShortText = "-s"
                    LongText = Environment::Default::Show
                    Description = "Show system and build variables."
                    Usage = "ism environment show"
                    MinimumArguments = 0
                end
            end
        end
    end
end
