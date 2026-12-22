module ISM
    module Option
        class Environment
            class Reset
                module Default
                    ShortText = "-r"
                    LongText = Environment::Default::Reset
                    Description = "Restore automatic selection."
                    Usage = "ism environment reset [variable]"
                    MinimumArguments = 1
                end
            end
        end
    end
end
