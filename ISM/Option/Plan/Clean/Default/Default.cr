module ISM
    module Option
        class Plan
            class Clean
                module Default

                    ShortText = "-c"
                    LongText = "clean"
                    Description = "Review and remove unneeded software."
                    CannotClean = "Cleanup cannot start"
                    Reason = "ISM cannot determine what to keep without explicit requests or installed component providers."
                    Usage = "#{CommandLine::Default::Name} plan clean"
                    Examples = Array(String){"#{CommandLine::Default::Name} plan clean"}

                end
            end
        end
    end
end
