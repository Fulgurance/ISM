module ISM

    module Option

        class Settings

            class SetChrootSystemVariantId < CommandLine::Option

                module Default

                    ShortText = "-svai"
                    LongText = "setvariantid"
                    Description = "Set the variant ID for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setvariantid [variantid]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setvariantid desktop"}
                    LegacyName = "setchrootsystemvariantid"
                    SetText = "Setting chroot system variant id to "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            legacyName: Default::LegacyName)
                end

                def start
                    Ism.settings.setChrootSystemVariantId(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
