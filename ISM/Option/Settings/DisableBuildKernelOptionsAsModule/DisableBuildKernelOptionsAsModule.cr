module ISM

    module Option

        class Settings

            class DisableBuildKernelOptionsAsModule < CommandLine::Option

                module Default

                    ShortText = "-dbkoam"
                    LongText = "disablebuildkerneloptionsasmodule"
                    Description = "Disable the preference for loadable modules for the system. Explicit requirements take priority."
                    Usage = "#{CommandLine::Default::Name} settings system disablebuildkerneloptionsasmodule"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system disablebuildkerneloptionsasmodule"}
                    LegacyName = "disablebuildkerneloptionsasmodule"
                    LegacyShortcut = "-dbkoam"
                    SetText = "Disabling the preference for building kernel options as loadable modules for the system"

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
                    Ism.settings.setBuildKernelOptionsAsModule(false)
                    ISM::Core::Notification.runningProcess(Default::SetText)
                end

            end

        end

    end

end
