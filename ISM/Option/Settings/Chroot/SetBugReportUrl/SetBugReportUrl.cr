module ISM

    module Option

        class Settings

            class Chroot

                class SetBugReportUrl < CommandLine::Option

                    module Default

                        ShortText = "-sbru"
                        LongText = "setbugreporturl"
                        Description = "Set the bug report URL for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbugreporturl [bugreporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbugreporturl https://example.org/issues"}
                        SetText = "Setting the chroot system bug report url to "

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
                        Ism.settings.setChrootSystemBugReportUrl(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
