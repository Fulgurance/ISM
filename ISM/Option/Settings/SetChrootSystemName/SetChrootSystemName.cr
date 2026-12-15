module ISM

    module Option

        class Settings

            class SetChrootSystemName < CommandLine::Option

                module Default

                    ShortText = "-sn"
                    LongText = "setname"
                    Description = "Set the name for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setname [name]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setname MyLinux"}
                    LegacyName = "setchrootsystemname"
                    LegacyShortcut = "-scsn"
                    SetText = "Setting chroot system name to "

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
                    Ism.settings.setChrootSystemName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
