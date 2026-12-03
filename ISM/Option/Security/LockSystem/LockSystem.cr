module ISM

    module Option

        class Security

            class LockSystem < CommandLine::Option

                module Default

                    ShortText = "-l"
                    LongText = "locksystem"
                    Description = "Lock access to the system"
                    SetText = "Locking access to the system"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        ISM::Core::Security.setSystemAccess(commandLine: Ism, locked: true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                end

            end

        end

    end

end
