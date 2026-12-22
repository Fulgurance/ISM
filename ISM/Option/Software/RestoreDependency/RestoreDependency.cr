module ISM
    module Option
        class Software
            class RestoreDependency < CommandLine::Option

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
                    Ism.changeDependencyExclusion(request: ARGV[1], dependency: ARGV[3], exclude: false)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end
        end
    end
end
