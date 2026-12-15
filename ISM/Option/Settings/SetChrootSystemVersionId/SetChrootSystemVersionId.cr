module ISM

    module Option

        class Settings

            class SetChrootSystemVersionId < CommandLine::Option

                module Default

                    ShortText = "-svi"
                    LongText = "setversionid"
                    Description = "Set the version ID for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setversionid [versionid]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setversionid 1.0"}
                    LegacyName = "setchrootsystemversionid"
                    LegacyShortcut = "-scsvi"
                    SetText = "Setting chroot system version ID to "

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
                    Ism.settings.setChrootSystemVersionId(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
