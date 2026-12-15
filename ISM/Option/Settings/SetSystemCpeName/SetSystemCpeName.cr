module ISM

    module Option

        class Settings

            class SetSystemCpeName < CommandLine::Option

                module Default

                    ShortText = "-sscpen"
                    LongText = "setsystemcpename"
                    Description = "Set the CPE name of the system to be installed"
                    SetText = "Setting the system CPE name to "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        Ism.settings.setSystemCpeName(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
