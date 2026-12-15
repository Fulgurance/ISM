module ISM

    module Option

        class Settings

            class SetChrootSystemName < CommandLine::Option

                module Default

                    ShortText = "-scsn"
                    LongText = "setchrootsystemname"
                    Description = "Set the system name of the system to be installed in the chroot"
                    SetText = "Setting chroot system name to "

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
                        Ism.settings.setChrootSystemName(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
