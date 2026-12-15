module ISM

    module Option

        class Settings

            class SetSystemRelease < CommandLine::Option

                module Default

                    ShortText = "-sr"
                    LongText = "setrelease"
                    Description = "Set the release for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setrelease [release]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setrelease 1"}
                    LegacyName = "setsystemrelease"
                    LegacyShortcut = "-ssr"
                    SetText = "Setting the system release to "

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
                    Ism.settings.setSystemRelease(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
