module ISM

    module Option

        class Settings

            class SetSystemPrivacyPolicyUrl < CommandLine::Option

                module Default

                    ShortText = "-sppu"
                    LongText = "setprivacypolicyurl"
                    Description = "Set the privacy policy URL for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setprivacypolicyurl [privacypolicyurl]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setprivacypolicyurl https://example.org/privacy"}
                    LegacyName = "setsystemprivacypolicyurl"
                    LegacyShortcut = "-ssppu"
                    SetText = "Setting the system privacy policy url to "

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
                    Ism.settings.setSystemPrivacyPolicyUrl(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
