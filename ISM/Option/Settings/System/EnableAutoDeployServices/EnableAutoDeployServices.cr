module ISM

    module Option

        class Settings

            class System

                class EnableAutoDeployServices < CommandLine::Option

                    module Default

                        ShortText = "-eads"
                        LongText = "enableautodeployservices"
                        Description = "Enable automatic service deployment for the system."
                        Usage = "#{CommandLine::Default::Name} settings system enableautodeployservices"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system enableautodeployservices"}
                        SetText = "Enabling automatic service deployment for the system"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        Ism.settings.setAutoDeployServices(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
