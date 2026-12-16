module ISM

    module Option

        class Software

            class ShowBlacklist < CommandLine::Option

                module Default

                    ShortText = "-sbl"
                    LongText = "showblacklist"
                    Description = "List blocked software and versions."
                    Usage = "#{CommandLine::Default::Name} software showblacklist"
                    Examples = Array(String){"#{CommandLine::Default::Name} software showblacklist"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 0,
                            subjectFirst: false)
                end

                def start
                    Ism.showBlacklist
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
