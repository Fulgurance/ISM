module ISM

    module Option

        class Implementation

            class Show < CommandLine::Option
                def initialize
                    super(shortText: Implementation::Default::ShowShort, longText: Implementation::Default::Show, description: Implementation::Default::ShowDescription,
                                usage: Implementation::Default::ShowUsage, examples: [Implementation::Default::ListExample, Implementation::Default::ShowExample],
                                subjectFirst: true, optionalSubject: true)
                end

                def start
                    if ARGV.size == 2
                        Ism.registry.display(kind: Implementation::Default::Kind)
                    else
                        Ism.registry.display(kind: Implementation::Default::Kind, query: ARGV[1])
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
