module ISM

    module Option

        class Security

            class LockSystem < CommandLine::Option

                module Default

                    ShortText = "-l"
                    LongText = "locksystem"
                    Description = "Lock access to protected library and executable directories."
                    Usage = "#{CommandLine::Default::Name} security locksystem"
                    Examples = Array(String){"#{CommandLine::Default::Name} security locksystem"}
                    SetText = "Locking access to the system"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    if ARGV.size == 2
                        ISM::Core::Security.setSystemAccess(commandLine: Ism, explicitRequest: true, locked: true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
