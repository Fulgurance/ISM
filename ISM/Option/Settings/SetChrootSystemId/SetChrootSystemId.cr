module ISM

    module Option

        class Settings

            class SetChrootSystemId < CommandLine::Option

                module Default

                    ShortText = "-scsi"
                    LongText = "setchrootsystemid"
                    Description = "Set the system id of the system to be installed in the chroot"
                    SetText = "Setting chroot system id to "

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
                        Ism.settings.setChrootSystemId(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
