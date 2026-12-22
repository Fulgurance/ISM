module ISM
    module Option
        class Software
            class Update
                module Default
                    Heading = "Software update"

                    ShortText = "-u"
                    LongText = "update"
                    Description = "Review available updates for installed software and confirm the installation plan."
                    Usage = "#{CommandLine::Default::Name} software update [name] ..."
                    Examples = Array(String){"#{CommandLine::Default::Name} software update [name] ..."}
                    UpdateTitle = "Checking for available updates: "

                end
            end
        end
    end
end
