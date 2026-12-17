module ISM

    module Option

        class Software

            class AddDependency < CommandLine::Option

                module Default

                    ShortText = "-ad"
                    LongText = "adddependency"
                    Description = "Require additional software locally for every release or one version."
                    Usage = "#{CommandLine::Default::Name} software [name] adddependency [dependency]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Firefox adddependency Libxml2",
                        "#{CommandLine::Default::Name} software Icu-78.1.0 adddependency '@BaseLibraries-Main:Brotli>=1.0.0'"
                    }

                end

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
                    Ism.changeAdditionalDependency(request: ARGV[1], dependency: ARGV[3], add: true)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
