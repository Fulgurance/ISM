module ISM

    module Option

        class Settings

            class SetChrootSystemSupportUrl < CommandLine::Option

                module Default

                    ShortText = "-ssu"
                    LongText = "setsupporturl"
                    Description = "Set the support URL for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setsupporturl [supporturl]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setsupporturl https://example.org/support"}
                    LegacyName = "setchrootsystemsupporturl"
                    LegacyShortcut = "-scssu"
                    SetText = "Setting the chroot system support url to "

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
                    Ism.settings.setChrootSystemSupportUrl(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
