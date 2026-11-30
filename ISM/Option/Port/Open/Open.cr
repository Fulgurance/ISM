module ISM

    module Option

        class Port

            class Open < CommandLine::Option

                module Default

                    ShortText = "-o"
                    LongText = "open"
                    Description = "Open the specified port"
                    OpenText = "Opening port "
                    OpenTextError1 = "Failed to open the port: "
                    OpenTextError2 = ". Check the port URL and accept its public keys to open it."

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

                        if port.open
                            ISM::Core::Notification.runningProcess(Default::OpenText+"#{("@#{port.name}").colorize(Colorize::ColorRGB.new(255,100,100))}")
                        else
                            ISM::Core::Notification.error(Default::OpenTextError1+"#{port.name.colorize(:red)}"+Default::OpenTextError2,nil)
                        end
                    end
                end

            end

        end
        
    end

end
