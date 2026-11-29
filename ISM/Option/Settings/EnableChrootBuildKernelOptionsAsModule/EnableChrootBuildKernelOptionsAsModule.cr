module ISM

    module Option

        class Settings

            class EnableChrootBuildKernelOptionsAsModule < CommandLine::Option

                module Default

                    ShortText = "-ecbkoam"
                    LongText = "enablechrootbuildkerneloptionsasmodule"
                    Description = "Enable the preference for building kernel options as loadable modules for the chroot"
                    SetText = "Enabling the preference for building kernel options as loadable modules for the chroot"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        Ism.settings.setChrootBuildKernelOptionsAsModule(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                end

            end

        end
        
    end

end
