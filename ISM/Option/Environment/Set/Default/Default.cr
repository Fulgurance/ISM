module ISM
    module Option
        class Environment
            class Set
                module Default
                    ShortText = "-set"
                    LongText = Environment::Default::Set
                    Description = "Set a permitted value."
                    Usage = "ism environment set [variable] [value]"
                    MinimumArguments = 2
                end
            end
        end
    end
end
