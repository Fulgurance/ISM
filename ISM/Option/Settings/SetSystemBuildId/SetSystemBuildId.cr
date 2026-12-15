module ISM

    module Option

        class Settings

            class SetSystemBuildId < CommandLine::Option

                module Default

                    ShortText = "-sbi"
                    LongText = "setbuildid"
                    Description = "Set the build ID for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setbuildid [buildid]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setbuildid 20261215"}
                    LegacyName = "setsystembuildid"
                    LegacyShortcut = "-ssbi"
                    SetText = "Setting the system build id to "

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
                    Ism.settings.setSystemBuildId(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
