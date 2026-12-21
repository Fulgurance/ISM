module ISM

    module Option

        class Settings

            class System

                class SetFullName < CommandLine::Option

                    module Default

                        ShortText = "-sfn"
                        LongText = "setfullname"
                        Description = "Set the full name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setfullname [fullname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setfullname \"My Linux Distribution\""}
                        SetText = "Setting the full system name to "

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        Ism.settings.setSystemFullName(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
