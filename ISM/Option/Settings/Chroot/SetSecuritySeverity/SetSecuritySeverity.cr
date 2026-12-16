module ISM

    module Option

        class Settings

            class Chroot

                class SetSecuritySeverity < CommandLine::Option

                    module Default

                        SetText = "Setting the chroot security severity to %s"
                        ShortText = "-ss"
                        LongText = "setsecurityseverity"
                        Description = "Set the chroot security severity to low, medium, high or critical."
                        Usage = "#{CommandLine::Default::Name} settings chroot setsecurityseverity [severity]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setsecurityseverity high"}

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        Ism.settings.setSecurity(chroot: true, severity: ARGV.last)
                        Core::Notification.runningProcess(Default::SetText % ARGV.last)
                    rescue exception : ArgumentError
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end

                end

            end

        end

    end

end
