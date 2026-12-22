module ISM
    module Option
        class Software
            class Blacklist
                module Default
                    Heading = "Software blacklist"
                    Status = "Blocked"
                    Label = "Version"

                    ShortText = "-bl"
                    LongText = "blacklist"
                    Description = "Prevent installation of a software or one exact version."
                    Usage = "#{CommandLine::Default::Name} software blacklist [name]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software blacklist Python-3.13.0"}

                end
            end
        end
    end
end
