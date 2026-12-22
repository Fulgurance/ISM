module ISM
    module Option
        class Settings
            class System
                class SetSecuritySeverity < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.securitySeverity
                        Ism.settings.setSecurity(chroot: false, severity: ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.securitySeverity, chroot: false)
                    rescue exception : ArgumentError
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end

                end
            end
        end
    end
end
