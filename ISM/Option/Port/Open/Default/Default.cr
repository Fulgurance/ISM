module ISM
    module Option
        class Port
            class Open
                module Default

                    PortAlreadyOpenMessage = "Port %s%s %s"

                    ShortText = "-o"
                    LongText = "open"
                    Description = "Register a remote port by URL or a local port by directory."
                    Usage = "#{CommandLine::Default::Name} port open [url or path]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} port open https://github.com/Fulgurance/WebBrowsers-Main",
                        "#{CommandLine::Default::Name} port open /home/zohran/Ports/WebBrowsers-Main"
                    }
                    OpenText = "Opening port "
                    OpenLocalPortText = "Opening local port "
                    LocalPortAlreadyOpenText = "Local port "
                    LocalAlreadyOpenText = " is already open. "
                    InvalidSourceText = "Could not open port source %s. Reason: %s"
                    ExpectedLocalDirectoryText = "The local port path is not a directory: %s"
                    RemoteSourcePattern = /\A(?:[A-Za-z][A-Za-z0-9+.-]*:\/\/|[^\/]+@[^\/:]+:)/
                    AlreadyOpenText = " already open."
                    SkippingText = "Skipping."

                end
            end
        end
    end
end
