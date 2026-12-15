module ISM

    module Option

        class Settings

            class SetChrootSystemTargetArchitecture < CommandLine::Option

                module Default

                    ShortText = "-star"
                    LongText = "settargetarchitecture"
                    Description = "Set the target architecture for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot settargetarchitecture [targetarchitecture]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetarchitecture x86_64"}
                    LegacyName = "setchrootsystemtargetarchitecture"
                    LegacyShortcut = "-scstar"
                    SetText = "Setting chroot system target architecture to "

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
                    Ism.settings.setChrootSystemTargetArchitecture(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
