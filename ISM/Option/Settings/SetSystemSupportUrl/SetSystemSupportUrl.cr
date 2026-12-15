module ISM

    module Option

        class Settings

            class SetSystemSupportUrl < CommandLine::Option

                module Default

                    ShortText = "-ssu"
                    LongText = "setsupporturl"
                    Description = "Set the support URL for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setsupporturl [supporturl]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setsupporturl https://example.org/support"}
                    LegacyName = "setsystemsupporturl"
                    LegacyShortcut = "-sssu"
                    SetText = "Setting the system support url to "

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
                    Ism.settings.setSystemSupportUrl(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
