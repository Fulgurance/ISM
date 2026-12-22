module ISM
    module Option
        class Port
            class Close < CommandLine::Option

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

                            ISM::Port.delete(ARGV[2])
                            Core::Interface.portResult(name: name, port: port, status: Core::Interface::Default::Closed)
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
