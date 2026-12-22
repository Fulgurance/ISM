module ISM
    module KernelDependencySolver
        # Represents a condition or a group of conditions.
        class KconfigCondition
            getter operator : String
            getter value : String
            getter children : Array(KconfigCondition)

            # Creates a leaf or an operator node.
            # Example: KconfigCondition.new("VALUE", "USB") creates a USB leaf.
            def initialize(@operator : String,
                           @value : String = "",
                           @children = Array(KconfigCondition).new)
            end

            # Writes the expression using Crystal’s standard printing method.
            # Example: printing the tree for USB && PCI writes "(USB && PCI)".
            def to_s(io : IO) : Nil
                case @operator
                when "VALUE"
                    io << @value
                when "!"
                    io << "!"
                    @children[0].to_s(io)
                else
                    io << "("
                    @children[0].to_s(io)
                    io << " #{@operator} "
                    @children[1].to_s(io)
                    io << ")"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
