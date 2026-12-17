module ISM

    module Option

        class Software

            class ShowBuildEnvironment < CommandLine::Option

                module Default

                    ShortText = "-sbe"
                    LongText = "showbuildenvironment"
                    Description = "Show build variables and where each value comes from."
                    Usage = "#{CommandLine::Default::Name} software [name] showbuildenvironment"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python showbuildenvironment"}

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
                    Ism.beginSecurityPlanning
                    Ism.showBuildEnvironment(software: software)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
