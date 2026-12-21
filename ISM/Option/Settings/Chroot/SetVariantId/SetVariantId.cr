module ISM

    module Option

        class Settings

            class Chroot

                class SetVariantId < CommandLine::Option

                    module Default

                        ShortText = "-svai"
                        LongText = "setvariantid"
                        Description = "Set the variant ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setvariantid [variantid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setvariantid desktop"}
                        SetText = "Setting chroot system variant id to "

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
                        Ism.settings.setChrootSystemVariantId(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
