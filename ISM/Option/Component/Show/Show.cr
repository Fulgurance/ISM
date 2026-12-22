module ISM

    module Option

        class Component

            class Show < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::ShowShort, longText: Component::Default::Show, description: Component::Default::ShowDescription,
                                usage: Component::Default::ShowUsage, examples: [Component::Default::ListExample, Component::Default::SearchExample, Component::Default::SelectExample],
                                subjectFirst: true, optionalSubject: true)
                end

                def start
                    if ARGV.size == 2
                        Ism.registry.display(kind: Component::Default::Kind)
                    else
                        Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1])
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
