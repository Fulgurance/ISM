module ISM

    module Option

        class Settings

            class SetSystemDescription < CommandLine::Option

                module Default

                    ShortText = "-ssd"
                    LongText = "setsystemdescription"
                    Description = "Set the description of the system to be installed"
                    SetText = "Setting the system description to "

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
                        Ism.settings.setSystemDescription(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
