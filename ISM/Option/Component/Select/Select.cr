module ISM

    module Option

        class Component

            class Select < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::SelectShort, longText: Component::Default::Select, description: Component::Default::SelectDescription,
                                usage: Component::Default::SelectUsage, examples: [Component::Default::SelectExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::Select, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
