module ISM

    module Option

        class Settings

            class SetSystemTargetVendor < CommandLine::Option

                module Default

                    ShortText = "-stv"
                    LongText = "settargetvendor"
                    Description = "Set the target vendor for the system."
                    Usage = "#{CommandLine::Default::Name} settings system settargetvendor [targetvendor]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetvendor pc"}
                    LegacyName = "setsystemtargetvendor"
                    LegacyShortcut = "-sstv"
                    SetText = "Setting system target vendor to "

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
                    Ism.settings.setSystemTargetVendor(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
