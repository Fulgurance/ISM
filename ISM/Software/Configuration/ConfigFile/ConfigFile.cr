class ISM::Software::Configuration
    class ConfigFile
        getter grammar : Grammar
        getter path : String
        getter description : String
        getter format : String
        getter creatable : Bool
        getter entries = Array(Entry).new

        def initialize(data, fields)
            @path = Configuration.value(data, fields, "path", "")
            @description = Configuration.value(data, fields, "description", "")
            @format = Configuration.value(data, fields, "format", "")
            @creatable = Configuration.flag(data, fields, "creatable")

            unless Configuration.safePath?(@path) && !@description.empty? && Default::Formats.includes?(@format)
                Configuration.invalid
            end

            @grammar = ISM::Error.guard { Grammar.new(data, fields, @format) }
        end
    end
end
