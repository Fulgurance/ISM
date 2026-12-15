module ISM

    module Option

        class Settings

            class EnableAutoDeployServices < CommandLine::Option

                module Default

                    ShortText = "-eads"
                    LongText = "enableautodeployservices"
                    Description = "Enable automatic service deployment for the system."
                    Usage = "#{CommandLine::Default::Name} settings system enableautodeployservices"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system enableautodeployservices"}
                    LegacyName = "enableautodeployservices"
                    LegacyShortcut = "-eads"
                    SetText = "Enabling automatic service deployment for the system"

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
                    Ism.settings.setAutoDeployServices(true)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
