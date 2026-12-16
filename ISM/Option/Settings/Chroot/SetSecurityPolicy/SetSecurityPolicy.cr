module ISM

    module Option

        class Settings

            class Chroot

                class SetSecurityPolicy < CommandLine::Option

                    module Default

                        SetText = "Setting the chroot security policy to %s"
                        ShortText = "-sp"
                        LongText = "setsecuritypolicy"
                        Description = "Set the chroot security policy to disabled, permissive, interactive or strict."
                        Usage = "#{CommandLine::Default::Name} settings chroot setsecuritypolicy [policy]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setsecuritypolicy strict"}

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
                        Ism.settings.setSecurity(chroot: true, policy: ARGV.last)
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
