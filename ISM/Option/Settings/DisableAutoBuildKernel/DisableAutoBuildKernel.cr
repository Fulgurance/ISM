module ISM

    module Option

        class Settings

            class DisableAutoBuildKernel < CommandLine::Option

                module Default

                    ShortText = "-dabk"
                    LongText = "disableautobuildkernel"
                    Description = "Disable automatic kernel rebuilds when software requirements change for the system."
                    Usage = "#{CommandLine::Default::Name} settings system disableautobuildkernel"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system disableautobuildkernel"}
                    LegacyName = "disableautobuildkernel"
                    LegacyShortcut = "-dabk"
                    SetText = "Disabling automatic kernel building for the system"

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
                    Ism.settings.setAutoBuildKernel(false)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
