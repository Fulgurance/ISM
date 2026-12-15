module ISM

    module Option

        class Settings

            class SetChrootSystemFullName < CommandLine::Option

                module Default

                    ShortText = "-scsfn"
                    LongText = "setchrootsystemfullname"
                    Description = "Set the system full name of the system to be installed in the chroot"
                    SetText = "Setting chroot system full name to "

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
                        Ism.settings.setChrootSystemFullName(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
