module ISM
    module Option
        class Component
            class SetDefault < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::SetDefaultShort, longText: Component::Default::SetDefault, description: Component::Default::SetDefaultDescription,
                                usage: Component::Default::SetDefaultUsage, examples: [Component::Default::SetDefaultExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::SetDefault, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
