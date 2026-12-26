module ISM
    module Option
        class Component
            class SetupAll < CommandLine::Option
                def initialize
                    super(shortText: Component::Default::SetupShort, longText: Component::Default::Setup,
                          description: Component::Default::SetupDescription, usage: Component::Default::SetupUsage, examples: [Component::Default::SetupUsage])
                end

                def start
                    Ism.registry.setupAll
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
