module ISM

    module Option

        class Settings

            class SetSystemVersionId < CommandLine::Option

                module Default

                    ShortText = "-svi"
                    LongText = "setversionid"
                    Description = "Set the version ID for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setversionid [versionid]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setversionid 1.0"}
                    LegacyName = "setsystemversionid"
                    LegacyShortcut = "-ssvi"
                    SetText = "Setting the system version ID to "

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
