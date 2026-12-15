module ISM

    module Option

        class Settings

            class SetSystemHomeUrl < CommandLine::Option

                module Default

                    ShortText = "-sshu"
                    LongText = "setsystemhomeurl"
                    Description = "Set the home url of the system to be installed"
                    SetText = "Setting the system home url to "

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
                        Ism.settings.setSystemHomeUrl(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
