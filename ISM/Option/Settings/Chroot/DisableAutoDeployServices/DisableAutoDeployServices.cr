module ISM

    module Option

        class Settings

            class Chroot

                class DisableAutoDeployServices < CommandLine::Option

                    module Default

                        ShortText = "-dads"
                        LongText = "disableautodeployservices"
                        Description = "Disable automatic service deployment for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot disableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disableautodeployservices"}
                        SetText = "Disabling automatic service deployment for the chroot"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setChrootAutoDeployServices(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
