module ISM

    module Option

        class Software

            class ResetBuildEnvironment < CommandLine::Option

                module Default

                    ShortText = "-rbe"
                    LongText = "resetbuildenvironment"
                    Description = "Clear all build variables at the selected scope."
                    Usage = "#{CommandLine::Default::Name} software [name] resetbuildenvironment"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python resetbuildenvironment"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            subjectFirst: true)
                end

                def start
                    software = Ism.preferenceTarget(request: ARGV[1])
                    settings = Ism.localPreferences(software: software)
                    settings.environment.clear
                    Ism.savePreferences(software: software, settings: settings)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
