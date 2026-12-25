module ISM
    module Option
        class Component
            class Disable < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::DisableShort, longText: Component::Default::Disable, description: Component::Default::DisableDescription,
                                usage: Component::Default::DisableUsage, examples: [Component::Default::DisableExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::Disable, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
