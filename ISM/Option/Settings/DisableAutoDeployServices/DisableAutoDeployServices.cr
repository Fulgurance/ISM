module ISM

    module Option

        class Settings

            class DisableAutoDeployServices < CommandLine::Option

                module Default

                    ShortText = "-dads"
                    LongText = "disableautodeployservices"
                    Description = "Disable automatic service deployment for the system."
                    Usage = "#{CommandLine::Default::Name} settings system disableautodeployservices"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system disableautodeployservices"}
                    LegacyName = "disableautodeployservices"
                    LegacyShortcut = "-dads"
                    SetText = "Disabling automatic service deployment for the system"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            legacyName: Default::LegacyName,
                            legacyShortcut: Default::LegacyShortcut)
                end

                def start
                    Ism.settings.setAutoDeployServices(false)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
