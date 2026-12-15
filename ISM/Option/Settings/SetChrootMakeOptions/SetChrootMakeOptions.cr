module ISM

    module Option

        class Settings

            class SetChrootMakeOptions < CommandLine::Option

                module Default

                    ShortText = "-smo"
                    LongText = "setmakeoptions"
                    Description = "Set parallel make jobs for the chroot. Use -j followed by the job count."
                    Usage = "#{CommandLine::Default::Name} settings chroot setmakeoptions [-jN]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setmakeoptions -j8"}
                    LegacyName = "setchrootmakeoptions"
                    LegacyShortcut = "-scmo"
                    SetText = "Setting chroot make options to "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            legacyName: Default::LegacyName,
                            legacyShortcut: Default::LegacyShortcut)
                end

                def start
                    Ism.settings.setChrootMakeOptions(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
