module ISM

    module Option

        class Settings

            class DisableChrootBuildKernelOptionsAsModule < CommandLine::Option

                module Default

                    ShortText = "-dcbkoam"
                    LongText = "disablechrootbuildkerneloptionsasmodule"
                    Description = "Disable the preference for building kernel options as loadable modules for the chroot"
                    SetText = "Disabling the preference for building kernel options as loadable modules for the chroot"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        Ism.settings.setChrootBuildKernelOptionsAsModule(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                end

            end

        end
        
    end

end
