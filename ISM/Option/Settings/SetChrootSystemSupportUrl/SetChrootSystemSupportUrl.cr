module ISM

    module Option

        class Settings

            class SetChrootSystemSupportUrl < CommandLine::Option

                module Default

                    ShortText = "-scssu"
                    LongText = "setchrootsystemsupporturl"
                    Description = "Set the system support url of the system to be installed in the chroot"
                    SetText = "Setting the chroot system support url to "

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
                        Ism.settings.setChrootSystemSupportUrl(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
