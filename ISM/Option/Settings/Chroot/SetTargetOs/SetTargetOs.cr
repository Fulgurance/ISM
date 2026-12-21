module ISM

    module Option

        class Settings

            class Chroot

                class SetTargetOs < CommandLine::Option

                    module Default

                        ShortText = "-sto"
                        LongText = "settargetos"
                        Description = "Set the target operating system for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot settargetos [targetos]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetos linux"}
                        SetText = "Setting chroot system target OS to "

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
                        Ism.settings.setChrootSystemTargetOs(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
