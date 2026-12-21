module ISM

    module Option

        class Settings

            class System

                class SetMakeOptions < CommandLine::Option

                    module Default

                        ShortText = "-smo"
                        LongText = "setmakeoptions"
                        Description = "Set parallel make jobs for the system. Use -j followed by the job count."
                        Usage = "#{CommandLine::Default::Name} settings system setmakeoptions [-jN]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setmakeoptions -j8"}
                        SetText = "Setting make options to "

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
                        Ism.settings.setMakeOptions(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
