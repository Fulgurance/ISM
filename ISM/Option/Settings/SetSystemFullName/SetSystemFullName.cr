module ISM

    module Option

        class Settings

            class SetSystemFullName < CommandLine::Option

                module Default

                    ShortText = "-ssfn"
                    LongText = "setsystemfullname"
                    Description = "Set the full name of the system to be installed"
                    SetText = "Setting the full system name to "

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
                        Ism.settings.setSystemFullName(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
