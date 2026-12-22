module ISM
    class KernelOptionCatalog
        class Definition

            getter name : String
            getter inherited : Array(String)
            getter conditions = Array(String).new
            getter prompts = Array(String).new
            getter promptLabels = Array(String).new
            property kind = ""
            property transitional = false
            getter defaults = Array(String).new
            getter help = Array(String).new

            # Records one declaration and the conditions enclosing it.
            # Example: USB inside "if PCI" inherits PCI.
            def initialize(@name : String, @inherited : Array(String))
            end

        end
    end
end
