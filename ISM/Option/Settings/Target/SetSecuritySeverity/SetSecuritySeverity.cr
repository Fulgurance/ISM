module ISM

    module Option

        class Settings

            class Target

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
                        previous = Ism.settings.targetSecuritySettings.securitySeverity
                        Ism.settings.setSecurity(forTarget: true, severity: ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.targetSecuritySettings.securitySeverity, forTarget: true)
                    rescue exception : ArgumentError
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end

                end
            end
        end
    end
end
