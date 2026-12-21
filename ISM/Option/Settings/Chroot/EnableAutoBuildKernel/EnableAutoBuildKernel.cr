module ISM

    module Option

        class Settings

            class Chroot

                class EnableAutoBuildKernel < CommandLine::Option

                    module Default

                        ShortText = "-eabk"
                        LongText = "enableautobuildkernel"
                        Description = "Enable automatic kernel rebuilds when software requirements change for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot enableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enableautobuildkernel"}
                        SetText = "Enabling automatic kernel building for the chroot"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setChrootAutoBuildKernel(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
