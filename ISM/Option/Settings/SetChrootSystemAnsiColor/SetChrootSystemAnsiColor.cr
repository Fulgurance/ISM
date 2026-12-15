module ISM

    module Option

        class Settings

            class SetChrootSystemAnsiColor < CommandLine::Option

                module Default

                    ShortText = "-scsac"
                    LongText = "setchrootsystemansicolor"
                    Description = "Set the ANSI color of the system to be installed in the chroot"
                    SetText = "Setting chroot system ANSI color to "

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
                        Ism.settings.setChrootSystemAnsiColor(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
