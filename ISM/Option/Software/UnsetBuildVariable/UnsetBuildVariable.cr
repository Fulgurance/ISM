module ISM

    module Option

        class Software

            class UnsetBuildVariable < CommandLine::Option

                module Default

                    ShortText = "-ubv"
                    LongText = "unsetbuildvariable"
                    Description = "Remove one override and inherit the previous value."
                    Usage = "#{CommandLine::Default::Name} software [name] unsetbuildvariable [variable]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python unsetbuildvariable CFLAGS"}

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
                    software = Ism.preferenceTarget(request: ARGV[1])
                    settings = Ism.localPreferences(software: software)
                    settings.setVariable(name: ARGV[3], value: nil)
                    Ism.savePreferences(software: software, settings: settings)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
