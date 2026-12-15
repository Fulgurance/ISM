module ISM

    module Option

        class Settings

            class SetSystemName < CommandLine::Option

                module Default

                    ShortText = "-sn"
                    LongText = "setname"
                    Description = "Set the name for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setname [name]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setname MyLinux"}
                    LegacyName = "setsystemname"
                    LegacyShortcut = "-ssn"
                    SetText = "Setting system name to "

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
                    Ism.settings.setSystemName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
