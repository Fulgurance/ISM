module ISM
    module Option
        class Kernel
            class Search
                module Default
                    Heading = "Kernel search"

                    ShortText = "-s"
                    LongText = "search"
                    Description = "Search kernel symbols and show their descriptions, supported states and current values."
                    Usage = "#{CommandLine::Default::Name} kernel search [kerneloption]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} kernel search CONFIG_USB",
                        "#{CommandLine::Default::Name} kernel search CONFIG_USB_XHCI_HCD"
                    }
                    NoKernelText = "Select a kernel before searching its symbols."
                    NoMatchesText = "No kernel symbols match %s."
                    IntegerValue = "decimal integer"
                    HexadecimalValue = "hexadecimal number"
                    StringValue = "string"
                    FailedSearchText = "Failed to search kernel symbols for %s."
                    NoDescriptionText = "No description provided by Kconfig."

                end
            end
        end
    end
end
