module ISM

    module Option

        class Settings

            class DisableChrootAutoBuildKernel < CommandLine::Option

                module Default

                    ShortText = "-dabk"
                    LongText = "disableautobuildkernel"
                    Description = "Disable automatic kernel rebuilds when software requirements change for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot disableautobuildkernel"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disableautobuildkernel"}
                    LegacyName = "disablechrootautobuildkernel"
                    LegacyShortcut = "-dcabk"
                    SetText = "Disabling automatic kernel building for the chroot"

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
                    Ism.settings.setChrootAutoBuildKernel(false)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
