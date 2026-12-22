module ISM
    module Option
        class Software
            class Unblacklist < CommandLine::Option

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
                    software = Ism.preferenceTarget(request: ARGV[2], removing: true)
                    settings = Ism.localPreferences(software: software)
                    settings.blocked = false
                    Ism.savePreferences(software: software, settings: settings)
                    Core::Interface.result(title: Default::Heading, label: Default::Label, value: software.version.presence || Core::Interface::Default::AllVersions, status: Default::Status, negative: false, software: Core::Interface.softwareLabel(software: software))
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end
        end
    end
end
