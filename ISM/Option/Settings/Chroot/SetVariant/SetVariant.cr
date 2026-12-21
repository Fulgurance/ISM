module ISM

    module Option

        class Settings

            class Chroot

                class SetVariant < CommandLine::Option

                    module Default

                        ShortText = "-sva"
                        LongText = "setvariant"
                        Description = "Set the variant for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setvariant [variant]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setvariant Desktop"}
                        SetText = "Setting chroot system variant to "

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
                        Ism.settings.setChrootSystemVariant(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
