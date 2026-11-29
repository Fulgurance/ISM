module ISM

    module Option

        class Settings

            class DisableBuildKernelOptionsAsModule < CommandLine::Option

                module Default

                    ShortText = "-dbkoam"
                    LongText = "disablebuildkerneloptionsasmodule"
                    Description = "Disable the preference for building kernel options as loadable modules for the system"
                    SetText = "Disabling the preference for building kernel options as loadable modules for the system"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        Ism.settings.setBuildKernelOptionsAsModule(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                end

            end

        end
        
    end

end
