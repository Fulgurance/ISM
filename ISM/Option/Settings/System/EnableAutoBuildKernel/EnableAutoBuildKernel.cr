module ISM

    module Option

        class Settings

            class System

                class EnableAutoBuildKernel < CommandLine::Option

                    module Default

                        ShortText = "-eabk"
                        LongText = "enableautobuildkernel"
                        Description = "Enable automatic kernel rebuilds when software requirements change for the system."
                        Usage = "#{CommandLine::Default::Name} settings system enableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system enableautobuildkernel"}
                        SetText = "Enabling automatic kernel building for the system"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setAutoBuildKernel(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
