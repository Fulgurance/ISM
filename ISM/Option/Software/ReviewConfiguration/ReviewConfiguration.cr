module ISM
    module Option
        class Software
            class ReviewConfiguration < CommandLine::Option

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 2, multiple: false, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::History.execute(request: ARGV[1], filter: ARGV[3], review: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
