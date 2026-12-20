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

            # Check the live option flag or the selected dependencies before reusing an
            # answer. Clearing a required choice must still raise an error.
            struct Resolution
                getter active : Bool

                def initialize(@component : Information, @active : Bool, @option : Option? = nil)
                    @selected = @option ? nil : @component.selectedDependencies.dup
                end

                def current? : Bool
                    if option = @option
                        return option.active == @active
                    end
                    @selected == @component.selectedDependencies
                end
            end

            getter location : String

            def initialize(@component : String, @choice : String, @negative : Bool, @location : String)
                @key = {@component.downcase, @choice.downcase}
            end

            private def matches(reference, fullName)
                candidate = reference.starts_with?('@') ? fullName : fullName.partition(':').last
                reference.compare(candidate, case_insensitive: true) == 0
            end

            def satisfied? : Bool
                active = Ism.componentChoice(@key) { |components| resolve(components) }
                active != @negative
            end

            private def resolve(components : Array(Information)?) : Resolution
                if !components || components.empty?
                    raise Failure.new("#{@location} Unknown component #{@component}.", Core::ExitCode::UnknownComponent)
                end
                if components.map(&.fullName).uniq.size > 1
                    raise Failure.new("#{@location} Ambiguous component #{@component}. Specify @Port:Component.")
                end
                configured = components.select(&.isConfigured)
                if configured.empty?
                    raise Failure.new("#{@location} Configure #{@component} before using this requirement.", Core::ExitCode::UnconfiguredSystemComponent)
                end
                if configured.size > 1
                    raise Failure.new("#{@location} Several versions of #{@component} are configured.")
                end

                component = configured.first
                choices = component.uniqueDependencies.flatten.uniq.select { |name| matches(@choice, name) }
                options = component.options.reject(&.isPass).select do |option|
                    if @choice.starts_with?('@')
                        option.declaredDependencies.any? { |dep| matches(@choice, dep.fullName) && matches(option.name, dep.fullName) }
                    else
                        option.name.compare(@choice, case_insensitive: true) == 0
                    end
                end
                case choices.size + options.size
                when 0
                    raise Failure.new("#{@location} Unknown choice #{@choice} for #{@component}.")
                when 1
                    if name = choices.first?
                        if component.getMissingSelectedDependencies.any?(&.includes?(name))
                            raise Failure.new("#{@location} Select a dependency for #{@component} first.", Core::ExitCode::MissingSelectedDependency)
                        end
                        Resolution.new(component, component.uniqueDependencyIsEnabled(name))
                    else
                        Resolution.new(component, options.first.active, options.first)
                    end
                else
                    raise Failure.new("#{@location} Ambiguous choice #{@choice} for #{@component}. Specify @Port:Software.")
                end
            end
        end

        module ConditionalRequirements
            alias Conditions = Hash(Tuple(Bool, Int32), Array(ComponentCondition))
            property conditions : Conditions?

            # The graph indexes all alternatives. Installation records use only effective requirements.
            def declaredKernelDependencies
                @kernelDependencies
            end

            def declaredDependencies
                @dependencies
            end

            private def effective(entries : Array(T), kernel : Bool, enabled = true) : Array(T) forall T
                guards = @conditions
                return entries unless guards
                result = [] of T
                entries.each_with_index do |entry, index|
                    chain = guards[{kernel, index}]?
                    result << entry if !chain || (enabled && chain.all?(&.satisfied?))
                end
                result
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
            end
        end
    end
end
