module ISM
    module Option
        class Software
            class Unblacklist
                module Default
                    Heading = "Software blacklist"
                    Status = "Removed from blacklist"
                    Label = "Version"

                    ShortText = "-ubl"
                    LongText = "unblacklist"
                    Description = "Remove the blacklist rule for this name or exact version."
                    Usage = "#{CommandLine::Default::Name} software unblacklist [name]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software unblacklist Python-3.13.0"}

                end
            end
        end
    end
end
