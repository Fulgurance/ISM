module ISM

    module Option

        class Software

            class ExcludeDependency < CommandLine::Option

                module Default

                    ShortText = "-ed"
                    LongText = "excludedependency"
                    Description = "Skip a mandatory port dependency for this software or release. This can break builds or installed software."
                    Usage = "#{CommandLine::Default::Name} software [name] excludedependency [dependency]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Libreoffice excludedependency Postgresql",
                        "#{CommandLine::Default::Name} software Libreoffice-25.8.3-r2 excludedependency Postgresql"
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
                    Ism.changeDependencyExclusion(request: ARGV[1], dependency: ARGV[3], exclude: true)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
