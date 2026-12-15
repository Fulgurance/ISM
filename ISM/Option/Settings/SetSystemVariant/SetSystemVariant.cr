module ISM

    module Option

        class Settings

            class SetSystemVariant < CommandLine::Option

                module Default

                    ShortText = "-sva"
                    LongText = "setvariant"
                    Description = "Set the variant for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setvariant [variant]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setvariant Desktop"}
                    LegacyName = "setsystemvariant"
                    SetText = "Setting the system variant to "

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
                    Ism.settings.setSystemVariant(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
