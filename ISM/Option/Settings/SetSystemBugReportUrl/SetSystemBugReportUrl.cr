module ISM

    module Option

        class Settings

            class SetSystemBugReportUrl < CommandLine::Option

                module Default

                    ShortText = "-ssbru"
                    LongText = "setsystembugreporturl"
                    Description = "Set the bug report url of the system to be installed"
                    SetText = "Setting the system bug report url to "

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
                        Ism.settings.setSystemBugReportUrl(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
