module ISM

    module Option

        class Settings

            class SetSystemVersion < CommandLine::Option

                module Default

                    ShortText = "-ssv"
                    LongText = "setsystemversion"
                    Description = "Set the version of the system to be installed"
                    SetText = "Setting the system version to "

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
                        Ism.settings.setSystemVersion(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
