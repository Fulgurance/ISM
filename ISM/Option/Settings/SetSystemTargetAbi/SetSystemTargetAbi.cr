module ISM

    module Option

        class Settings

            class SetSystemTargetAbi < CommandLine::Option

                module Default

                    ShortText = "-sta"
                    LongText = "settargetabi"
                    Description = "Set the target ABI for the system."
                    Usage = "#{CommandLine::Default::Name} settings system settargetabi [targetabi]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetabi gnu"}
                    LegacyName = "setsystemtargetabi"
                    LegacyShortcut = "-ssta"
                    SetText = "Setting system target ABI to "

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
                    Ism.settings.setSystemTargetAbi(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
