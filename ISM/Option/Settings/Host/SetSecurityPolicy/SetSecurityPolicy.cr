module ISM

    module Option

        class Settings

            class Host

                class SetSecurityPolicy < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.hostSettings.securityPolicy
                        Ism.hostSettings.setSecurity(forTarget: false, policy: ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.securityPolicy, forTarget: false)
                    rescue exception : ArgumentError
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end

                end
            end
        end
    end
end
