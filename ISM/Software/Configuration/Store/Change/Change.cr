class ISM::Software::Configuration
    class Store
        class Change
            getter choices = Hash(Entry, Bool).new
            getter file : ConfigFile
            getter original : String?
            property parser : Parser
            property remove = false
            property adopted = false
            property backup : String?
            property temporary : String?
            property published = false

            def initialize(@file, @original)
                @parser = Parser.open(@file, @original || "")
            end
        end
    end
end
