module ISM

    module Option

        class Settings

            class Chroot

                class DisableBuildKernelOptionsAsModule < CommandLine::Option

                    module Default

                        ShortText = "-dbkoam"
                        LongText = "disablebuildkerneloptionsasmodule"
                        Description = "Disable the preference for loadable modules for the chroot. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings chroot disablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disablebuildkerneloptionsasmodule"}
                        SetText = "Disabling the preference for building kernel options as loadable modules for the chroot"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setChrootBuildKernelOptionsAsModule(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
