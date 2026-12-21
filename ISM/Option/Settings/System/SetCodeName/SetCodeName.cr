module ISM

    module Option

        class Settings

            class System

                class SetCodeName < CommandLine::Option

                    module Default

                        ShortText = "-scn"
                        LongText = "setcodename"
                        Description = "Set the code name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setcodename [codename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setcodename Aurora"}
                        SetText = "Setting the system code name to "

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
                        Ism.settings.setSystemCodeName(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
