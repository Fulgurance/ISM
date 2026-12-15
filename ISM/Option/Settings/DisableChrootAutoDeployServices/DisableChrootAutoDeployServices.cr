module ISM

    module Option

        class Settings

            class DisableChrootAutoDeployServices < CommandLine::Option

                module Default

                    ShortText = "-dads"
                    LongText = "disableautodeployservices"
                    Description = "Disable automatic service deployment for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot disableautodeployservices"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disableautodeployservices"}
                    LegacyName = "disablechrootautodeployservices"
                    LegacyShortcut = "-dcads"
                    SetText = "Disabling automatic service deployment for the chroot"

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
                    Ism.settings.setChrootAutoDeployServices(false)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
