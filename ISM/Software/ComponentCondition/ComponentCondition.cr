module ISM
    class Software
        # Keep conditions independent of the machine that parses or indexes the port.
        struct ComponentCondition
            def_clone

            getter location : String

            def initialize(@component : String, @choice : String, @negative : Bool, @location : String)
            end

            def checkPending(pending, previous, links, consumer)
                key = "Component:#{@component.split(':').last}"

                if choices = pending[key]?
                    provider = Ism.registry.find(key, @choice)
                    old = previous[key]? || [] of String

                    if old.includes?(provider) != choices.includes?(provider)
                        links[provider] = consumer
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def satisfied? : Bool
                active = Ism.registry.active?(@component, @choice)
                active != @negative
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
