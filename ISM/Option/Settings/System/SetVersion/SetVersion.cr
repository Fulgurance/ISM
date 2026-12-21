module ISM

    module Option

        class Settings

            class System

                class SetVersion < CommandLine::Option

                    module Default

                        ShortText = "-sv"
                        LongText = "setversion"
                        Description = "Set the version for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setversion [version]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setversion 1.0"}
                        SetText = "Setting the system version to "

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
                        Ism.settings.setSystemVersion(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
