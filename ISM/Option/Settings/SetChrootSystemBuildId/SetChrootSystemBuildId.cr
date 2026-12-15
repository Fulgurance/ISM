module ISM

    module Option

        class Settings

            class SetChrootSystemBuildId < CommandLine::Option

                module Default

                    ShortText = "-sbi"
                    LongText = "setbuildid"
                    Description = "Set the build ID for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setbuildid [buildid]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbuildid 20261215"}
                    LegacyName = "setchrootsystembuildid"
                    LegacyShortcut = "-scsbi"
                    SetText = "Setting chroot system build id to "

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
                    Ism.settings.setChrootSystemBuildId(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
