module ISM
    module Option
        class Software
            class ShowConfigurationHistory < CommandLine::Option

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 0, multiple: true, subjectFirst: true, optionalSubject: true)
                end

                def start
                    global = matches(argument: ARGV[1])
                    request = global ? nil : ARGV[1]

                    filter = global ? ARGV[2]? : ARGV[3]?
                    ISM::Software::Configuration::History.execute(request: request, filter: filter)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
