module ISM

    module Option

        class Security

            class Audit < CommandLine::Option

                module Default

                    ShortText = "-a"
                    LongText = "audit"
                    Description = "Check installed software against the available security advisories."
                    Usage = "#{CommandLine::Default::Name} security audit"
                    Examples = Array(String){"#{CommandLine::Default::Name} security audit"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 0)
                end

                def start
                    Ism.auditSecurity
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::AuditFailure)
                end

            end

        end

    end

end
