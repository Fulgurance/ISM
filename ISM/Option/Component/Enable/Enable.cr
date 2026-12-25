module ISM
    module Option
        class Component
            class Enable < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::EnableShort, longText: Component::Default::Enable, description: Component::Default::EnableDescription,
                                usage: Component::Default::EnableUsage, examples: [Component::Default::EnableExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::Enable, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
