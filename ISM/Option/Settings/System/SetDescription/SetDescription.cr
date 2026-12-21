module ISM

    module Option

        class Settings

            class System

                class SetDescription < CommandLine::Option

                    module Default

                        ShortText = "-sd"
                        LongText = "setdescription"
                        Description = "Set the description for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setdescription [description]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setdescription \"My Linux Distribution\""}
                        SetText = "Setting the system description to "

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
                        Ism.settings.setSystemDescription(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
