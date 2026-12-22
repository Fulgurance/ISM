module ISM

    module Option

        class Component

            class Search < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::SearchShort, longText: Component::Default::Search, description: Component::Default::SearchDescription,
                                usage: Component::Default::SearchUsage, examples: [Component::Default::SearchExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::Search, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
