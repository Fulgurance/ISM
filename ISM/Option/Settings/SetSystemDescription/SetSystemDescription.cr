module ISM

    module Option

        class Settings

            class SetSystemDescription < CommandLine::Option

                module Default

                    ShortText = "-sd"
                    LongText = "setdescription"
                    Description = "Set the description for the system."
                    Usage = "#{CommandLine::Default::Name} settings system setdescription [description]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system setdescription \"My Linux Distribution\""}
                    LegacyName = "setsystemdescription"
                    LegacyShortcut = "-ssd"
                    SetText = "Setting the system description to "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            legacyName: Default::LegacyName,
                            legacyShortcut: Default::LegacyShortcut)
                end

                def start
                    Ism.settings.setSystemDescription(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
