module ISM
    module Option
        class Software
            class SearchConfiguration < CommandLine::Option

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 1, optionalSubject: true, multiple: false, subjectFirst: true)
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
