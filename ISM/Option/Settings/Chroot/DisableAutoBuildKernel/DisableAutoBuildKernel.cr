module ISM

    module Option

        class Settings

            class Chroot

                class DisableAutoBuildKernel < CommandLine::Option

                    module Default

                        ShortText = "-dabk"
                        LongText = "disableautobuildkernel"
                        Description = "Disable automatic kernel rebuilds when software requirements change for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot disableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disableautobuildkernel"}
                        SetText = "Disabling automatic kernel building for the chroot"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setChrootAutoBuildKernel(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
