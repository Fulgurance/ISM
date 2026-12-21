module ISM

    module Option

        class Settings

            class Chroot

                class SetMakeOptions < CommandLine::Option

                    module Default

                        ShortText = "-smo"
                        LongText = "setmakeoptions"
                        Description = "Set parallel make jobs for the chroot. Use -j followed by the job count."
                        Usage = "#{CommandLine::Default::Name} settings chroot setmakeoptions [-jN]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setmakeoptions -j8"}
                        SetText = "Setting chroot make options to "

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
                        Ism.settings.setChrootMakeOptions(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
