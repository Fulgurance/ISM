module ISM

    module Option

        class Settings

            class SetSystemBugReportUrl < CommandLine::Option

                module Default

                    ShortText = "-sbru"
                    LongText = "setbugreporturl"
                    Description = "Set the bug report URL for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setbugreporturl [bugreporturl]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setbugreporturl https://example.org/issues"}
                    LegacyName = "setsystembugreporturl"
                    LegacyShortcut = "-ssbru"
                    SetText = "Setting the system bug report url to "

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
                    Ism.settings.setSystemBugReportUrl(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
