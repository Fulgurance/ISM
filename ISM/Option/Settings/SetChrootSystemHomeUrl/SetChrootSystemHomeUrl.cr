module ISM

    module Option

        class Settings

            class SetChrootSystemHomeUrl < CommandLine::Option

                module Default

                    ShortText = "-shu"
                    LongText = "sethomeurl"
                    Description = "Set the home URL for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot sethomeurl [homeurl]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot sethomeurl https://example.org"}
                    LegacyName = "setchrootsystemhomeurl"
                    LegacyShortcut = "-scshu"
                    SetText = "Setting the chroot system home url to "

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
                    Ism.settings.setChrootSystemHomeUrl(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
