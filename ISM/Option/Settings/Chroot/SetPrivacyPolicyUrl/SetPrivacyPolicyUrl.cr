module ISM

    module Option

        class Settings

            class Chroot

                class SetPrivacyPolicyUrl < CommandLine::Option

                    module Default

                        ShortText = "-sppu"
                        LongText = "setprivacypolicyurl"
                        Description = "Set the privacy policy URL for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setprivacypolicyurl [privacypolicyurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setprivacypolicyurl https://example.org/privacy"}
                        SetText = "Setting the chroot system privacy policy url to "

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
                        Ism.settings.setChrootSystemPrivacyPolicyUrl(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
