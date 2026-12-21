module ISM

    module Option

        class Settings

            class System

                class DisableAutoBuildKernel < CommandLine::Option

                    module Default

                        ShortText = "-dabk"
                        LongText = "disableautobuildkernel"
                        Description = "Disable automatic kernel rebuilds when software requirements change for the system."
                        Usage = "#{CommandLine::Default::Name} settings system disableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system disableautobuildkernel"}
                        SetText = "Disabling automatic kernel building for the system"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setAutoBuildKernel(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
