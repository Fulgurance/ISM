module ISM

    module Option

        class Settings

            class System

                class EnableBuildKernelOptionsAsModule < CommandLine::Option

                    module Default

                        ShortText = "-ebkoam"
                        LongText = "enablebuildkerneloptionsasmodule"
                        Description = "Enable the preference for loadable modules for the system. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings system enablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system enablebuildkerneloptionsasmodule"}
                        SetText = "Enabling the preference for building kernel options as loadable modules for the system"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setBuildKernelOptionsAsModule(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
