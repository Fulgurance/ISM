module ISM

    module Option

        class Settings

            class EnableAutoBuildKernel < CommandLine::Option

                module Default

                    ShortText = "-eabk"
                    LongText = "enableautobuildkernel"
                    Description = "Enable automatic kernel rebuilds when software requirements change for the system."
                    Usage = "#{CommandLine::Default::Name} settings system enableautobuildkernel"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system enableautobuildkernel"}
                    LegacyName = "enableautobuildkernel"
                    LegacyShortcut = "-eabk"
                    SetText = "Enabling automatic kernel building for the system"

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
                    Ism.settings.setAutoBuildKernel(true)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
