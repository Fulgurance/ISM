module ISM

    module Option

        class Settings

            class SetChrootSystemTargetVendor < CommandLine::Option

                module Default

                    ShortText = "-stv"
                    LongText = "settargetvendor"
                    Description = "Set the target vendor for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot settargetvendor [targetvendor]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetvendor pc"}
                    LegacyName = "setchrootsystemtargetvendor"
                    LegacyShortcut = "-scstv"
                    SetText = "Setting chroot system target vendor to "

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
                    Ism.settings.setChrootSystemTargetVendor(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
