module ISM
    class Software
        # Keep conditions independent of the machine that parses or indexes the port.
        struct ComponentCondition
            def_clone

            class Failure < ArgumentError
                getter code : Int32

                def initialize(message, @code = Core::ExitCode::DependencyResolutionFailure)
                    super(message)
                end
            end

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

        module ConditionalRequirements
            alias Conditions = Hash(Tuple(Bool, Int32), Array(ComponentCondition))
            property conditions : Conditions?

            # The graph indexes all alternatives. Installation records use only effective requirements.
            def declaredKernelDependencies
                @kernelDependencies
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def declaredDependencies
                @dependencies
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def effective(entries : Array(T), kernel : Bool, enabled = true) : Array(T) forall T
                guards = @conditions

                unless guards
                    return entries
                end
                result = [] of T

                entries.each_with_index do |entry, index|
                    chain = guards[{kernel, index}]?

                    if !chain || (enabled && chain.all?(&.satisfied?))
                        result << entry
                    end
                end
                result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end

        class RequirementBlock
            Reference = /(?:@[\w-]+:)?[\w.-]+/
            Header = /\A(#{Reference})\s+(!?=)\s+(#{Reference})\s+\?\z/
            getter conditions : ConditionalRequirements::Conditions?
            @stack = [] of ComponentCondition
            @pending = false

            def finish
                if @pending
                    raise ArgumentError.new("#{@stack.last.location} Empty component condition.")
                end
                @stack.clear
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def accept(line : String, path : String, number : Int32, base : Int32, kernel : Bool, index : Int32) : Bool
                text = line.strip
                indent = line.bytesize - line.lstrip.bytesize
                depth = (indent - base) // 4

                if indent < base || indent % 4 != 0 || depth > @stack.size || !line.starts_with?(" " * indent)
                    raise ArgumentError.new("#{path}:#{number} Use four spaces per dependency level.")
                end
                if @pending && depth < @stack.size
                    raise ArgumentError.new("#{@stack.last.location} Empty component condition.")
                end
                while @stack.size > depth
                    @stack.pop
                end
                if match = Header.match(text)
                    @stack << ComponentCondition.new(match[1], match[3], match[2] == "!=", "#{path}:#{number}")
                    @pending = true
                    return false
                end
                @pending = false

                unless @stack.empty?
                    guards = @conditions ||= ConditionalRequirements::Conditions.new
                    guards[{kernel, index}] = @stack.dup
                end
                true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
