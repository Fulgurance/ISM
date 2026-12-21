module ISM

    module Option

        class Settings

            class System

                class SetDefaultMirror < CommandLine::Option

                    module Default

                        ShortText = "-sdm"
                        LongText = "setdefaultmirror"
                        Description = "Set the mirror name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setdefaultmirror [mirror]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setdefaultmirror Uk"}
                        SetText = "Setting the default mirror for the system to "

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
                        Ism.settings.setDefaultMirror(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
