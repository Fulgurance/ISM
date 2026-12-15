module ISM

    module Option

        class Settings

            class SetSystemCodeName < CommandLine::Option

                module Default

                    ShortText = "-scn"
                    LongText = "setcodename"
                    Description = "Set the code name for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setcodename [codename]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setcodename Aurora"}
                    LegacyName = "setsystemcodename"
                    LegacyShortcut = "-sscn"
                    SetText = "Setting the system code name to "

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
                    Ism.settings.setSystemCodeName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
