module ISM
    module Option
        class Software
            class ConfigurationHistory < CommandLine::Option
                module Default
                    ShortText = "-co"
                    LongText = "configurationhistory"
                    Description = "Show recorded configuration changes."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] configurationhistory [optional keyword]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh configurationhistory MaxAuthTries"]
                end

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 1, multiple: true, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::Manager.execute(action: :history)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
