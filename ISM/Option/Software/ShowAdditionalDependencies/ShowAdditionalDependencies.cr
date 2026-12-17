module ISM

    module Option

        class Software

            class ShowAdditionalDependencies < CommandLine::Option

                module Default

                    ShortText = "-sad"
                    LongText = "showadditionaldependencies"
                    Description = "List local dependencies and their scope."
                    Usage = "#{CommandLine::Default::Name} software [name] showadditionaldependencies"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Firefox showadditionaldependencies"}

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
                    Ism.showAdditionalDependencies(request: ARGV[1])
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
