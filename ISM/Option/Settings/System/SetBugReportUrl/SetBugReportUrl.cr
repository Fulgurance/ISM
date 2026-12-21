module ISM

    module Option

        class Settings

            class System

                class SetBugReportUrl < CommandLine::Option

                    module Default

                        ShortText = "-sbru"
                        LongText = "setbugreporturl"
                        Description = "Set the bug report URL for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setbugreporturl [bugreporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setbugreporturl https://example.org/issues"}
                        SetText = "Setting the system bug report url to "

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
                        Ism.settings.setSystemBugReportUrl(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
