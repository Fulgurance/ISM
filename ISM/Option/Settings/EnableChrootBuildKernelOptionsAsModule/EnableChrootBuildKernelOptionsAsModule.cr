module ISM

    module Option

        class Settings

            class EnableChrootBuildKernelOptionsAsModule < CommandLine::Option

                module Default

                    ShortText = "-ebkoam"
                    LongText = "enablebuildkerneloptionsasmodule"
                    Description = "Enable the preference for loadable modules for the chroot. Explicit requirements take priority."
                    Usage = "#{CommandLine::Default::Name} settings chroot enablebuildkerneloptionsasmodule"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enablebuildkerneloptionsasmodule"}
                    LegacyName = "enablechrootbuildkerneloptionsasmodule"
                    LegacyShortcut = "-ecbkoam"
                    SetText = "Enabling the preference for building kernel options as loadable modules for the chroot"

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
                    Ism.settings.setChrootBuildKernelOptionsAsModule(true)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
