module ISM
    module Option
        class Software
            class Blacklist < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            subjectFirst: false)
                end

                def start
                    software = Ism.preferenceTarget(request: ARGV[2])
                    settings = Ism.localPreferences(software: software)
                    settings.blocked = true
                    Ism.savePreferences(software: software, settings: settings)
                    Core::Interface.result(title: Default::Heading, label: Default::Label, value: software.version.presence || Core::Interface::Default::AllVersions, status: Default::Status, negative: true, software: Core::Interface.softwareLabel(software: software))
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end
        end
    end
end
