module ISM
    module Option
        class Software
            class UnsetBuildVariable < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 2,
                            subjectFirst: true)
                end

                def start
                    software = Ism.preferenceTarget(request: ARGV[1])
                    settings = Ism.localPreferences(software: software)
                    settings.setVariable(name: ARGV[3], value: nil)
                    Ism.savePreferences(software: software, settings: settings)
                    Core::Interface.result(title: Default::Heading, label: Default::Label, value: ARGV[3], status: Default::Status, negative: false, software: Core::Interface.softwareLabel(software: software))
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end
        end
    end
end
