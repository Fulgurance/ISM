module ISM

    module Option

        class Settings

            class SetSystemFullName < CommandLine::Option

                module Default

                    ShortText = "-sfn"
                    LongText = "setfullname"
                    Description = "Set the full name for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setfullname [fullname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setfullname \"My Linux Distribution\""}
                    LegacyName = "setsystemfullname"
                    LegacyShortcut = "-ssfn"
                    SetText = "Setting the full system name to "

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
                    Ism.settings.setSystemFullName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
