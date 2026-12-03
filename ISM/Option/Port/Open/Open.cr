module ISM

    module Option

        class Port

            class Open < CommandLine::Option

                module Default

                    PortAlreadyOpenMessage = "Port %s%s %s"

                    ShortText = "-o"
                    LongText = "open"
                    Description = "Open the specified port"
                    OpenText = "Opening port "
                    AlreadyOpenText = " already open."
                    SkippingText = "Skipping."

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def convertUrlToPort(url : String) : ISM::Port
                    portName = url.lchop(url[0..url.rindex("/")])

                    if portName[-4..-1] == ".git"
                        portName = portName[0..-5]
                    end

                    return ISM::Port.new(portName,url)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        port = convertUrlToPort(ARGV[2])

                        result = port.open
                        portName = "@#{port.name}".colorize(ISM::Core::Colour::Default::PortName)

                        case result
                        when .opened?
                            ISM::Core::Notification.runningProcess("#{Default::OpenText}#{portName}")
                        when .already_open?
                            ISM::Core::Notification.runningProcess((ISM::Option::Port::Open::Default::PortAlreadyOpenMessage % {portName, Default::AlreadyOpenText, Default::SkippingText.colorize(ISM::Core::Colour::Default::Green)}))
                        end
                    end
                end

            end

        end
        
    end

end
