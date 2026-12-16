module ISM

    module Option

        class Software

            class ShowVulnerabilities < CommandLine::Option

                module Default

                    ShortText = "-sv"
                    LongText = "showvulnerabilities"
                    Description = "Show advisories for a software name or version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] showvulnerabilities"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python-3.13.0 showvulnerabilities"}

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
                    Ism.showVulnerabilities(request: ARGV[1])
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::AdvisoryLookupFailure)
                end

            end

        end

    end

end
