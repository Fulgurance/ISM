module ISM

    module Option

        class Settings

            class SetChrootSystemFullName < CommandLine::Option

                module Default

                    ShortText = "-sfn"
                    LongText = "setfullname"
                    Description = "Set the full name for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setfullname [fullname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setfullname \"My Linux Distribution\""}
                    LegacyName = "setchrootsystemfullname"
                    LegacyShortcut = "-scsfn"
                    SetText = "Setting chroot system full name to "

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
                    Ism.settings.setChrootSystemFullName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
