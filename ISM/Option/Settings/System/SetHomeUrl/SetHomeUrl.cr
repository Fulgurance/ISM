module ISM

    module Option

        class Settings

            class System

                class SetHomeUrl < CommandLine::Option

                    module Default

                        ShortText = "-shu"
                        LongText = "sethomeurl"
                        Description = "Set the home URL for the system."
                        Usage = "#{CommandLine::Default::Name} settings system sethomeurl [homeurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system sethomeurl https://example.org"}
                        SetText = "Setting the system home url to "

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
                        Ism.settings.setSystemHomeUrl(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
