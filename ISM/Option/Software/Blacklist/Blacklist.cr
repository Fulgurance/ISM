module ISM

    module Option

        class Software

            class Blacklist < CommandLine::Option

                module Default

                    ShortText = "-bl"
                    LongText = "blacklist"
                    Description = "Prevent installation of a software or one exact version."
                    Usage = "#{CommandLine::Default::Name} software blacklist [name]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software blacklist Python-3.13.0"}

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
                    software = Ism.preferenceTarget(request: ARGV[2])
                    settings = Ism.localPreferences(software: software)
                    settings.blocked = true
                    Ism.savePreferences(software: software, settings: settings)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

            end

        end

    end

end
