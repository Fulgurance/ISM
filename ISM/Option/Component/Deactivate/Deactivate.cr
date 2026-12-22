module ISM

    module Option

        class Component

            class Deactivate < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::DeactivateShort, longText: Component::Default::Deactivate, description: Component::Default::DeactivateDescription,
                                usage: Component::Default::DeactivateUsage, examples: [Component::Default::DeactivateExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::Deactivate, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
