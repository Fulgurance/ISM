module ISM

    module Option

        class Settings

            class SetChrootSystemPrivacyPolicyUrl < CommandLine::Option

                module Default

                    ShortText = "-sppu"
                    LongText = "setprivacypolicyurl"
                    Description = "Set the privacy policy URL for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setprivacypolicyurl [privacypolicyurl]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setprivacypolicyurl https://example.org/privacy"}
                    LegacyName = "setchrootsystemprivacypolicyurl"
                    LegacyShortcut = "-scsppu"
                    SetText = "Setting the chroot system privacy policy url to "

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
                    Ism.settings.setChrootSystemPrivacyPolicyUrl(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
