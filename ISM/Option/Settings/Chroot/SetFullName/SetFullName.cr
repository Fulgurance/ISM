module ISM

    module Option

        class Settings

            class Chroot

                class SetFullName < CommandLine::Option

                    module Default

                        ShortText = "-sfn"
                        LongText = "setfullname"
                        Description = "Set the full name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setfullname [fullname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setfullname \"My Linux Distribution\""}
                        SetText = "Setting chroot system full name to "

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
                        Ism.settings.setChrootSystemFullName(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
