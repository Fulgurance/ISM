module ISM

    module Option

        class Settings

            class System

                class SetId < CommandLine::Option

                    module Default

                        ShortText = "-si"
                        LongText = "setid"
                        Description = "Set the ID for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setid [id]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setid mylinux"}
                        SetText = "Setting the system id to "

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
                        Ism.settings.setSystemId(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
