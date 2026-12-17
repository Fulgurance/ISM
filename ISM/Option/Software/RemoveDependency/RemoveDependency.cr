module ISM

    module Option

        class Software

            class RemoveDependency < CommandLine::Option

                module Default

                    ShortText = "-rd"
                    LongText = "removedependency"
                    Description = "Remove a local dependency without uninstalling software."
                    Usage = "#{CommandLine::Default::Name} software [name] removedependency [dependency]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Firefox removedependency Libxml2"}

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
                    Ism.changeAdditionalDependency(request: ARGV[1], dependency: ARGV[3], add: false)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
