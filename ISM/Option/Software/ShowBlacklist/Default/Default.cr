module ISM
    module Option
        class Software
            class ShowBlacklist
                module Default

                    ShortText = "-sbl"
                    LongText = "showblacklist"
                    Description = "List blocked software and versions."
                    Usage = "#{CommandLine::Default::Name} software showblacklist"
                    Examples = Array(String){"#{CommandLine::Default::Name} software showblacklist"}

                end
            end
        end
    end
end
