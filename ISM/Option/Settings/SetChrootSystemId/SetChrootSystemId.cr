module ISM

    module Option

        class Settings

            class SetChrootSystemId < CommandLine::Option

                module Default

                    ShortText = "-si"
                    LongText = "setid"
                    Description = "Set the ID for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setid [id]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setid mylinux"}
                    LegacyName = "setchrootsystemid"
                    LegacyShortcut = "-scsi"
                    SetText = "Setting chroot system id to "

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
                    Ism.settings.setChrootSystemId(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
