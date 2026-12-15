module ISM

    module Option

        class Settings

            class SetChrootSystemVariant < CommandLine::Option

                module Default

                    ShortText = "-sva"
                    LongText = "setvariant"
                    Description = "Set the variant for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setvariant [variant]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setvariant Desktop"}
                    LegacyName = "setchrootsystemvariant"
                    SetText = "Setting chroot system variant to "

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
                    Ism.settings.setChrootSystemVariant(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
