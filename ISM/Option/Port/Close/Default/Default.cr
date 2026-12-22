module ISM
    module Option
        class Port
            class Close
                module Default

                    ShortText = "-c"
                    LongText = "close"
                    Description = "Close a registered port by name."
                    Usage = "#{CommandLine::Default::Name} port close [portname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} port close WebBrowsers-Main"}
                    CloseText = "Closing port "
                    CloseLocalPortText = "Closing local port "
                    NoMatchFoundText1 = "The port "
                    NoMatchFoundText2 = " is not open"

                end
            end
        end
    end
end
