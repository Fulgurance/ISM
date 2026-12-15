module ISM

    module Option

        class Settings

            class EnableChrootAutoDeployServices < CommandLine::Option

                module Default

                    ShortText = "-eads"
                    LongText = "enableautodeployservices"
                    Description = "Enable automatic service deployment for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot enableautodeployservices"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enableautodeployservices"}
                    LegacyName = "enablechrootautodeployservices"
                    LegacyShortcut = "-ecads"
                    SetText = "Enabling automatic service deployment for the chroot"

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
                    Ism.settings.setChrootAutoDeployServices(true)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
