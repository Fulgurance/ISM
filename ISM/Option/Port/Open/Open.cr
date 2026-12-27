module ISM
    module Option
        class Port
            class Open < CommandLine::Option

                getter openedPort : String?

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
                        ISM::Port.validateRemote(source: source)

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

                    if result.failed?
                        Ism.exitProgram(code: ISM::Core::ExitCode::PortOpenFailure)
                    end

                    status = Core::Interface::Default::Same

                    @openedPort = nil

                    if result.opened?
                        @openedPort = port.name
                        status = Core::Interface::Default::Open
                    end
                    Core::Interface.portResult(name: port.name, port: port, status: status)
                rescue exception
                    message = Default::InvalidSourceText % {source.inspect, exception.message}
                    ISM::Core::Notification.runningProcess(message: ISM::Core::Notification.colourReasonLabels(text: message, textColour: ISM::Core::Colour::Default::White), failed: true)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PortOpenFailure)
                end

            end
        end
    end
end
