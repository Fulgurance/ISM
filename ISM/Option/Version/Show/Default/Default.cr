module ISM
    module Option
        class Version
            class Show
                module Default

                    ShortText = "-s"
                    LongText = "show"
                    Description = "Display the current #{CommandLine::Default::Name} version."
                    Usage = "#{CommandLine::Default::Name} version show"
                    Examples = Array(String){"#{CommandLine::Default::Name} version show"}

                end
            end
        end
    end
end
