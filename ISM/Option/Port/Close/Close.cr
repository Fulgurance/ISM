module ISM

    module Option

        class Port

            class Close < CommandLine::Option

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

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        if ISM::Port.exists(ARGV[2])
                            name = ARGV[2].lchop(ISM::Port::Default::LocalPrefix).lchop(ISM::Port::Default::RemotePrefix)
                            port = Ism.ports.find { |entry| entry.name.compare(name, case_insensitive: true) == 0 }

                            if port && port.local?
                                colour = ISM::Core::Colour::Default::Green
                                message = "#{Default::CloseLocalPortText.colorize(colour).to_s}#{port.colouredDisplayName}#{ISM::Port::Default::LocalPortSourceText.colorize(colour).to_s}#{port.colouredLocalPath}"
                                ISM::Core::Notification.runningProcess(message)
                            else
                                ISM::Core::Notification.runningProcess("#{Default::CloseText}#{ARGV[2]}")
                            end
                            ISM::Port.delete(ARGV[2])
                        else
                            ISM::Core::Notification.error("#{Default::NoMatchFoundText1}#{ARGV[2]}#{Default::NoMatchFoundText2}",nil)
                            Ism.exitProgram(code: ISM::Core::ExitCode::PortNotOpen)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end
        
    end

end
