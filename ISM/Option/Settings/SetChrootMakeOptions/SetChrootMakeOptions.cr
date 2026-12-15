module ISM

    module Option

        class Settings

            class SetChrootMakeOptions < CommandLine::Option

                module Default

                    ShortText = "-scmo"
                    LongText = "setchrootmakeoptions"
                    Description = "Set the default number of parallel make jobs for chroot builds"
                    SetText = "Setting chroot make options to "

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
                        Ism.settings.setChrootMakeOptions(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
