module ISM

    module Option

        class Settings

            class SetSystemBuildId < CommandLine::Option

                module Default

                    ShortText = "-ssbi"
                    LongText = "setsystembuildid"
                    Description = "Set the build id of the system to be installed"
                    SetText = "Setting the system build id to "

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
                        Ism.settings.setSystemBuildId(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
