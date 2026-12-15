module ISM

    module Option

        class Settings

            class SetChrootSystemCodeName < CommandLine::Option

                module Default

                    ShortText = "-scn"
                    LongText = "setcodename"
                    Description = "Set the code name for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setcodename [codename]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setcodename Aurora"}
                    LegacyName = "setchrootsystemcodename"
                    LegacyShortcut = "-scscn"
                    SetText = "Setting chroot system code name to "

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
                    Ism.settings.setChrootSystemCodeName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
