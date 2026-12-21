module ISM
    module Option
        class Software
            class SearchConfiguration < CommandLine::Option
                module Default
                    ShortText = "-sec"
                    LongText = "searchconfiguration"
                    Description = "Find a configuration keyword or description."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] searchconfiguration [keyword]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh searchconfiguration MaxAuthTries"]
                end

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 2, multiple: false, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::Manager.execute(:search)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
