module ISM

    module Option

        class Settings

            class SetSystemRelease < CommandLine::Option

                module Default

                    ShortText = "-ssr"
                    LongText = "setsystemrelease"
                    Description = "Set the release of the system to be installed"
                    SetText = "Setting the system release to "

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
                        Ism.settings.setSystemRelease(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
