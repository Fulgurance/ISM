module ISM

    module Option

        class Component

            class Activate < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::ActivateShort, longText: Component::Default::Activate, description: Component::Default::ActivateDescription,
                                usage: Component::Default::ActivateUsage, examples: [Component::Default::ActivateExample],
                                minimumArguments: 2, subjectFirst: true)
                end

                def start
                    Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1], action: Component::Default::Activate, provider: ARGV[3])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
