module ISM

    module Option

        class Settings

            class System

                class DisableBuildKernelOptionsAsModule < CommandLine::Option

                    module Default

                        ShortText = "-dbkoam"
                        LongText = "disablebuildkerneloptionsasmodule"
                        Description = "Disable the preference for loadable modules for the system. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings system disablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system disablebuildkerneloptionsasmodule"}
                        SetText = "Disabling the preference for building kernel options as loadable modules for the system"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setBuildKernelOptionsAsModule(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
