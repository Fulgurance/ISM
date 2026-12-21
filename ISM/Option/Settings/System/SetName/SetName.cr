module ISM

    module Option

        class Settings

            class System

                class SetName < CommandLine::Option

                    module Default

                        ShortText = "-sn"
                        LongText = "setname"
                        Description = "Set the name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setname [name]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setname MyLinux"}
                        SetText = "Setting system name to "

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
                        Ism.settings.setSystemName(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
