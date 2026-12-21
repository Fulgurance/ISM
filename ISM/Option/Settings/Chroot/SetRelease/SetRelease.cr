module ISM

    module Option

        class Settings

            class Chroot

                class SetRelease < CommandLine::Option

                    module Default

                        ShortText = "-sr"
                        LongText = "setrelease"
                        Description = "Set the release for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setrelease [release]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setrelease 1"}
                        SetText = "Setting chroot system release to "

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
                        Ism.settings.setChrootSystemRelease(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
