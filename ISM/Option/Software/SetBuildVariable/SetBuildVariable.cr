module ISM
    module Option
        class Software
            class SetBuildVariable < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 3,
                            subjectFirst: true)
                end

                def start
                    software = Ism.preferenceTarget(request: ARGV[1])
                    settings = Ism.localPreferences(software: software)
                    settings.setVariable(name: ARGV[3], value: ARGV[4])
                    Ism.savePreferences(software: software, settings: settings)
                    Core::Interface.result(title: Default::Heading, label: ARGV[3], value: ARGV[4], status: Default::Status, negative: false, software: Core::Interface.softwareLabel(software: software))
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end
        end
    end
end
