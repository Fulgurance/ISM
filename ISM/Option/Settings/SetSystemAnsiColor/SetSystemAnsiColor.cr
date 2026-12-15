module ISM

    module Option

        class Settings

            class SetSystemAnsiColor < CommandLine::Option

                module Default

                    ShortText = "-ssac"
                    LongText = "setsystemansicolor"
                    Description = "Set the ANSI color of the system to be installed"
                    SetText = "Setting the system ANSI color to "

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
                        Ism.settings.setSystemAnsiColor(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
