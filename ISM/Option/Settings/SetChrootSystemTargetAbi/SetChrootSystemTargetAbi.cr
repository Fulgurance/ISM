module ISM

    module Option

        class Settings

            class SetChrootSystemTargetAbi < CommandLine::Option

                module Default

                    ShortText = "-sta"
                    LongText = "settargetabi"
                    Description = "Set the target ABI for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot settargetabi [targetabi]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetabi gnu"}
                    LegacyName = "setchrootsystemtargetabi"
                    LegacyShortcut = "-scsta"
                    SetText = "Setting chroot system target ABI to "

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
                    Ism.settings.setChrootSystemTargetAbi(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
