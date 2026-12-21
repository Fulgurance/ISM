module ISM

    module Option

        class Settings

            class System

                class DisableAutoDeployServices < CommandLine::Option

                    module Default

                        ShortText = "-dads"
                        LongText = "disableautodeployservices"
                        Description = "Disable automatic service deployment for the system."
                        Usage = "#{CommandLine::Default::Name} settings system disableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system disableautodeployservices"}
                        SetText = "Disabling automatic service deployment for the system"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setAutoDeployServices(false)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
