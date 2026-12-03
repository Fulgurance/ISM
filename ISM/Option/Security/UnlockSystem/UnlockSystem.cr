module ISM

    module Option

        class Security

            class UnlockSystem < CommandLine::Option

                module Default

                    ShortText = "-u"
                    LongText = "unlocksystem"
                    Description = "Unlock access to the system"
                    SetText = "Unlocking access to the system"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        ISM::Core::Security.setSystemAccess(commandLine: Ism, locked: false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                end

            end

        end

    end

end
