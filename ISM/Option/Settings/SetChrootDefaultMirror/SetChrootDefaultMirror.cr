module ISM

    module Option

        class Settings

            class SetChrootDefaultMirror < CommandLine::Option

                module Default

                    ShortText = "-sdm"
                    LongText = "setdefaultmirror"
                    Description = "Set the mirror name for the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot setdefaultmirror [mirror]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setdefaultmirror Uk"}
                    LegacyName = "setchrootdefaultmirror"
                    LegacyShortcut = "-scdm"
                    SetText = "Setting the default mirror for the chroot to "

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
                    Ism.settings.setChrootDefaultMirror(ARGV.last)
                    ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                end

            end

        end

    end

end
