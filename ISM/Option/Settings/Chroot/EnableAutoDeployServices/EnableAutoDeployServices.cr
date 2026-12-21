module ISM

    module Option

        class Settings

            class Chroot

                class EnableAutoDeployServices < CommandLine::Option

                    module Default

                        ShortText = "-eads"
                        LongText = "enableautodeployservices"
                        Description = "Enable automatic service deployment for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot enableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enableautodeployservices"}
                        SetText = "Enabling automatic service deployment for the chroot"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setChrootAutoDeployServices(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
