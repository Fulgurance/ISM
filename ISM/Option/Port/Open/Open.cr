module ISM

    module Option

        class Port

            class Open < CommandLine::Option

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

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                # Converts a repository URL or a local directory to a port registration.
                # Example: ./Demo becomes an absolute source path before staging starts.
                private def portFromSource(source : String) : ISM::Port
                    if Default::RemoteSourcePattern.matches?(source)
                        name = File.basename(source.rstrip('/')).rchop(".git")
                        return ISM::Port.new(name: name, url: source)
                    end

                    path = File.realpath(source)

                    if !Dir.exists?(path)
                        raise ArgumentError.new(Default::ExpectedLocalDirectoryText % {path})
                    end

                    name = File.basename(path).rchop(".git")
                    gitDirectory = File.exists?(File.join(path, ".git"))
                    bareRepository = File.file?(File.join(path, "HEAD")) && Dir.exists?(File.join(path, "objects"))
                    return ISM::Port.new(name: name, url: path, localDirectory: !gitDirectory && !bareRepository)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Prints local opening notices with a coloured name and full source path.
                # Example: reopening a port uses the same colours as opening it.
                private def localPortNotice(prefix : String, port : ISM::Port) : String
                    colour = ISM::Core::Colour::Default::White
                    return "#{prefix.colorize(colour).to_s}#{port.colouredDisplayName}#{ISM::Port::Default::LocalPortSourceText.colorize(colour).to_s}#{port.colouredLocalPath}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Opens the requested port and identifies local sources in the notification.
                # Example: a local directory prints its absolute path after the port name.
                def start
                    if ARGV.size != 3
                        showHelp
                        return
                    end

                    source = ARGV[2]
                    port = portFromSource(source: source)
                    result = port.open
                    portName = port.colouredDisplayName
                    skipping = Default::SkippingText.colorize(ISM::Core::Colour::Default::Green)

                    case result
                    when .opened?
                        if port.local?
                            ISM::Core::Notification.runningProcess(localPortNotice(prefix: Default::OpenLocalPortText, port: port))
                        else
                            ISM::Core::Notification.runningProcess("#{Default::OpenText.colorize(ISM::Core::Colour::Default::White)}#{portName}")
                        end
                    when .already_open?
                        if port.local?
                            ISM::Core::Notification.runningProcess("#{localPortNotice(prefix: Default::LocalPortAlreadyOpenText, port: port)}#{Default::LocalAlreadyOpenText.colorize(ISM::Core::Colour::Default::White).to_s}#{skipping.to_s}")
                        else
                            ISM::Core::Notification.runningProcess(Default::PortAlreadyOpenMessage % {portName, Default::AlreadyOpenText.colorize(ISM::Core::Colour::Default::White), skipping})
                        end
                    end
                rescue exception
                    message = Default::InvalidSourceText % {source.inspect, exception.message}
                    ISM::Core::Notification.runningProcess(message: ISM::Core::Notification.colourReasonLabels(text: message, textColour: ISM::Core::Colour::Default::White), failed: true)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PortOpenFailure)
                end

            end

        end
        
    end

end
