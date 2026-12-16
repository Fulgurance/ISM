module ISM

    module Option

        class Software

            class Unblacklist < CommandLine::Option

                module Default

                    ShortText = "-ubl"
                    LongText = "unblacklist"
                    Description = "Remove the blacklist rule for this name or exact version."
                    Usage = "#{CommandLine::Default::Name} software unblacklist [name]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software unblacklist Python-3.13.0"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            subjectFirst: false)
                end

                def start
                    software = Ism.preferenceTarget(request: ARGV[2], removing: true)
                    settings = Ism.localPreferences(software: software)
                    settings.blocked = false
                    Ism.savePreferences(software: software, settings: settings)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
