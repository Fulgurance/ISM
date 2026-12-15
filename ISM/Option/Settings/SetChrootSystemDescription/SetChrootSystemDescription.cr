module ISM

    module Option

        class Settings

            class SetChrootSystemDescription < CommandLine::Option

                module Default

                    ShortText = "-sd"
                    LongText = "setdescription"
                    Description = "Set the description for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setdescription [description]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setdescription \"My Linux Distribution\""}
                    LegacyName = "setchrootsystemdescription"
                    LegacyShortcut = "-scsd"
                    SetText = "Setting chroot system description to "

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
                    Ism.settings.setChrootSystemDescription(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
