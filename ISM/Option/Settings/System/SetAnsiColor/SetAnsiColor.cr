module ISM

    module Option

        class Settings

            class System

                class SetAnsiColor < CommandLine::Option

                    module Default

                        ShortText = "-sac"
                        LongText = "setansicolor"
                        Description = "Set the ANSI colour for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setansicolor [ansicolor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setansicolor \"1;32\""}
                        SetText = "Setting the system ANSI color to "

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
                        Ism.settings.setSystemAnsiColor(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
