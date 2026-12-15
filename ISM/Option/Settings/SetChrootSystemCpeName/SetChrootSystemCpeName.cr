module ISM

    module Option

        class Settings

            class SetChrootSystemCpeName < CommandLine::Option

                module Default

                    ShortText = "-scpe"
                    LongText = "setcpename"
                    Description = "Set the CPE name for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setcpename [cpename]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setcpename cpe:/o:example:mylinux:1.0"}
                    LegacyName = "setchrootsystemcpename"
                    LegacyShortcut = "-scscpen"
                    SetText = "Setting chroot system CPE name to "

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
                    Ism.settings.setChrootSystemCpeName(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
