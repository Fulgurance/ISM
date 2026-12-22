module ISM
    module Option
        class Port
            class Search
                module Default
                    Heading = "Port search"

                    ShortText = "-s"
                    LongText = "search"
                    Description = "Search registered ports by full or partial name."
                    Usage = "#{CommandLine::Default::Name} port search [portname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} port search Web"}
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."

                end
            end
        end
    end
end
