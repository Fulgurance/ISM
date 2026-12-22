class ISM::Software::Configuration
    class Entry
        getter renamedFrom : String?
        getter deprecated : Bool
        getter operations : Array(String)
        getter keyword : String
        getter description : String
        getter section : String
        getter kind : String
        getter defaultValue : String?
        getter minimum : String?
        getter maximum : String?
        getter values : Array(String)
        getter operator : String
        getter padding : Bool
        getter multiple : Bool
        getter separator : String
        getter units : Array(String)

        def initialize(data, fields, format)
            @renamedFrom = Configuration.value(data: data, fields: fields, key: Default::Renamed)
            @deprecated = Configuration.flag(data: data, fields: fields, key: Default::Deprecated)

            if previous = @renamedFrom
                unless Default::Keyword.matches?(previous)
                    Configuration.invalid
                end
            end

            @operations = Configuration.value(data, fields, Default::RequestsField, "").split

            unless (@operations - Default::Operations).empty? && @operations.uniq == @operations
                Configuration.invalid
            end

            @keyword = Configuration.value(data, fields, "keyword", "")
            @description = Configuration.value(data, fields, "description", "")
            @section = Configuration.value(data, fields, "section", "")
            @kind = Configuration.value(data, fields, "type", "")
            @defaultValue = Configuration.value(data, fields, "default")
            @minimum = Configuration.value(data, fields, "minimum")
            @maximum = Configuration.value(data, fields, "maximum")
            @operator = Configuration.value(data, fields, "operator", "=")

            if fields.has_key?("operator") && format != "assignment"
                Configuration.invalid
            end

            @padding = Configuration.flag(data, fields, "padding")

            unless @operator == "=" || (@operator == "+=" && format == "assignment" && @kind == "list")
                Configuration.invalid
            end

            @multiple = Configuration.flag(data, fields, "multiple")
            @separator = Configuration.value(data, fields, "separator", ",")

            if @separator == "space"
                @separator = " "
            end
            if @padding && (@operator != "+=" || @separator != " ")
                Configuration.invalid
            end

            @units = fields["units"]?.try(&.children.map { |line| data.scalar(line) }) || Array(String).new
            @values = fields["values"]?.try(&.children.map { |line| data.scalar(line) }) || Array(String).new

            ISM::Error.guard do
                unless Default::Keyword.matches?(@keyword) && Default::Types.includes?(@kind) && !@description.empty?
                    Configuration.invalid
                end
                if !@section.empty? && (format != "ini" || @section.includes?(']') || @section.includes?('['))
                    Configuration.invalid
                end
                if format == "assignment" && !@keyword.matches?(/\A[A-Za-z_][A-Za-z0-9_]*\z/)
                    Configuration.invalid
                end
                if @kind == "flag"
                    unless {"directive", "keyvalue"}.includes?(format)
                        Configuration.invalid
                    end
                    if @multiple || @defaultValue
                        Configuration.invalid
                    end

                    @values = ["true", "false"]
                end
                if @kind == "boolean"
                    @values = [Configuration.value(data, fields, "enabledValue", "true"), Configuration.value(data, fields, "disabledValue", "false")]
                end
                if fields.has_key?("values") && !{"list", "enumeration"}.includes?(@kind)
                    Configuration.invalid
                end
                if fields.has_key?("separator") && @kind != "list"
                    Configuration.invalid
                end
                if fields.has_key?("units") && !{"size", "duration"}.includes?(@kind)
                    Configuration.invalid
                end
                if @kind != "boolean" && (fields.has_key?("enabledValue") || fields.has_key?("disabledValue"))
                    Configuration.invalid
                end
                if @kind == "enumeration" && @values.empty?
                    Configuration.invalid
                end
                if @values.uniq.size != @values.size || (@units + @values).any? { |v| v.empty? || Default::Controls.matches?(v) }
                    Configuration.invalid
                end
                unless {",", ";", ":", " "}.includes?(@separator)
                    Configuration.invalid
                end
                if secret? && @defaultValue
                    Configuration.invalid
                end
                Validator.constraints(self)
                if value = @defaultValue
                    unless valid?(value)
                        Configuration.invalid
                    end
                end
            end
        end

        def secret?
            kind == "secret"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def valid?(value : String)
            if @padding && value.strip.empty?
                return false
            end
            Validator.valid?(self, value)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
