module ISM

    module Option

        class Settings

            class Chroot

                class SetCodeName < CommandLine::Option

                    module Default

                        ShortText = "-scn"
                        LongText = "setcodename"
                        Description = "Set the code name for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setcodename [codename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setcodename Aurora"}
                        SetText = "Setting chroot system code name to "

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
                        Ism.settings.setChrootSystemCodeName(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
