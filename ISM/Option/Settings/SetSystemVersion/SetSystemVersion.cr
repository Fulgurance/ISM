module ISM

    module Option

        class Settings

            class SetSystemVersion < CommandLine::Option

                module Default

                    ShortText = "-sv"
                    LongText = "setversion"
                    Description = "Set the version for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setversion [version]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setversion 1.0"}
                    LegacyName = "setsystemversion"
                    LegacyShortcut = "-ssv"
                    SetText = "Setting the system version to "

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
                    Ism.settings.setSystemVersion(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
