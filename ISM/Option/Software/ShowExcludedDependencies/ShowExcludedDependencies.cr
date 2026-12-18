module ISM

    module Option

        class Software

            class ShowExcludedDependencies < CommandLine::Option

                module Default

                    ShortText = "-sed"
                    LongText = "showexcludeddependencies"
                    Description = "List locally excluded port dependencies by release and scope."
                    Usage = "#{CommandLine::Default::Name} software [name] showexcludeddependencies"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Libreoffice showexcludeddependencies",
                        "#{CommandLine::Default::Name} software Libreoffice-25.8.3-r2 showexcludeddependencies"
                    }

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
                    Ism.showExcludedDependencies(request: ARGV[1])
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
