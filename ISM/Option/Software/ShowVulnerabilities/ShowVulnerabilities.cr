module ISM
    module Option
        class Software
            class ShowVulnerabilities < CommandLine::Option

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
                    Ism.showVulnerabilities(request: ARGV[1])
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::AdvisoryLookupFailure)
                end

            end
        end
    end
end
