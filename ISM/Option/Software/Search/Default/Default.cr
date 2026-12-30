module ISM

    module Option

        class Software

            class Search

                module Default

                    ShortText = "-se"
                    LongText = "search"
                    Description = "Search for software by its full or partial name."
                    Usage = "#{CommandLine::Default::Name} software search [softwarename]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software search python"}
                    Title = "Software search"
                    Inactive = Core::Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 197, green: 211, blue: 215), indexed: 252, basic: :white)
                    SingleMatch = "Match"
                    Matches = "Matches"
                    Installed = "Installed"
                    Absent = "Not installed"
                    Hint = "ism software %s show"
                    Again = "Search again"
                    Suggestion = "Did you mean"
                    Retry = "ism software search %s"
                    MinimumLength = 3
                    Distance = 2
                end
            end
        end
    end
end
