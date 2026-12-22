module ISM
    class Software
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
