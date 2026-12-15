module ISM

    module Option

        class Settings

            class SetSystemVariantId < CommandLine::Option

                module Default

                    ShortText = "-svai"
                    LongText = "setvariantid"
                    Description = "Set the variant ID for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setvariantid [variantid]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setvariantid desktop"}
                    LegacyName = "setsystemvariantid"
                    SetText = "Setting the system variant id to "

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
                    Ism.settings.setSystemVariantId(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
