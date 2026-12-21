module ISM

    module Option

        class Security

            class UnlockSystem < CommandLine::Option

                module Default

                    ShortText = "-u"
                    LongText = "unlocksystem"
                    Description = "Unlock access to protected library and executable directories."
                    Usage = "#{CommandLine::Default::Name} security unlocksystem"
                    Examples = Array(String){"#{CommandLine::Default::Name} security unlocksystem"}
                    SetText = "Unlocking access to the system"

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
                        ISM::Core::Security.setSystemAccess(commandLine: Ism, explicitRequest: true, locked: false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
