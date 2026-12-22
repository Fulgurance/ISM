class ISM::Software::Configuration
    abstract class Parser
        struct Occurrence
            getter index : Int32
            getter before : String
            getter value : String
            getter after : String
            getter quoted : Bool

            def initialize(@index, @before, @value, @after, @quoted)
            end
        end
    end
end
