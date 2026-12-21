module ISM

    module Option

        class Settings

            class Chroot

                class EnableBuildKernelOptionsAsModule < CommandLine::Option

                    module Default

                        ShortText = "-ebkoam"
                        LongText = "enablebuildkerneloptionsasmodule"
                        Description = "Enable the preference for loadable modules for the chroot. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings chroot enablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enablebuildkerneloptionsasmodule"}
                        SetText = "Enabling the preference for building kernel options as loadable modules for the chroot"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setChrootBuildKernelOptionsAsModule(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
