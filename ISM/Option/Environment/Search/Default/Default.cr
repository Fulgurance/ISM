module ISM
    module Option
        class Environment
            class Search
                module Default
                    ShortText = "-se"
                    LongText = Environment::Default::Search
                    Description = "Find variables and providers."
                    Usage = "ism environment search [query]"
                    MinimumArguments = 1
                end
            end
        end
    end
end
