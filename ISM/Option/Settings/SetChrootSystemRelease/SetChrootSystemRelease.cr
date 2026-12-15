module ISM

    module Option

        class Settings

            class SetChrootSystemRelease < CommandLine::Option

                module Default

                    ShortText = "-sr"
                    LongText = "setrelease"
                    Description = "Set the release for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setrelease [release]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setrelease 1"}
                    LegacyName = "setchrootsystemrelease"
                    LegacyShortcut = "-scr"
                    SetText = "Setting chroot system release to "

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
                    Ism.settings.setChrootSystemRelease(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
