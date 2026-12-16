module ISM

    module Option

        class Security

            class ShowVulnerabilities < CommandLine::Option

                module Default

                    ShortText = "-sv"
                    LongText = "showvulnerabilities"
                    Description = "Show advisories for a software name or version."
                    Usage = "#{CommandLine::Default::Name} security showvulnerabilities [softwarename]"
                    Examples = Array(String){"#{CommandLine::Default::Name} security showvulnerabilities Python-3.13.0"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                def start
                    Ism.showVulnerabilities(request: ARGV.last)
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: 1)
                end

            end

        end

    end

end
