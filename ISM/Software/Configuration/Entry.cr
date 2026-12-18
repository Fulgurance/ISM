class ISM::Software::Configuration
    class Entry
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
            @keyword = Configuration.value(data, fields, "keyword", "")
            @description = Configuration.value(data, fields, "description", "")
            @section = Configuration.value(data, fields, "section", "")
            @kind = Configuration.value(data, fields, "type", "")
            @defaultValue = Configuration.value(data, fields, "default")
            @minimum = Configuration.value(data, fields, "minimum")
            @maximum = Configuration.value(data, fields, "maximum")
            @operator = Configuration.value(data, fields, "operator", "=")
            Configuration.invalid if fields.has_key?("operator") && format != "assignment"
            @padding = Configuration.flag(data, fields, "padding")
            Configuration.invalid unless @operator == "=" || (@operator == "+=" && format == "assignment" && @kind == "list")
            @multiple = Configuration.flag(data, fields, "multiple")
            @separator = Configuration.value(data, fields, "separator", ",")
            @separator = " " if @separator == "space"
            Configuration.invalid if @padding && (@operator != "+=" || @separator != " ")
            @units = fields["units"]?.try(&.children.map { |line| data.scalar(line) }) || Array(String).new
            @values = fields["values"]?.try(&.children.map { |line| data.scalar(line) }) || Array(String).new
            Configuration.invalid unless Default::Keyword.matches?(@keyword) && Default::Types.includes?(@kind) && !@description.empty?
            Configuration.invalid if !@section.empty? && (format != "ini" || @section.includes?(']') || @section.includes?('['))
            Configuration.invalid if format == "assignment" && !@keyword.matches?(/\A[A-Za-z_][A-Za-z0-9_]*\z/)
            if @kind == "flag"
                Configuration.invalid unless {"directive", "keyvalue"}.includes?(format)
                Configuration.invalid if @multiple || @defaultValue
                @values = ["true", "false"]
            end
            if @kind == "boolean"
                @values = [Configuration.value(data, fields, "enabledValue", "true"), Configuration.value(data, fields, "disabledValue", "false")]
            end
            Configuration.invalid if fields.has_key?("values") && !{"list", "enumeration"}.includes?(@kind)
            Configuration.invalid if fields.has_key?("separator") && @kind != "list"
            Configuration.invalid if fields.has_key?("units") && !{"size", "duration"}.includes?(@kind)
            Configuration.invalid if @kind != "boolean" && (fields.has_key?("enabledValue") || fields.has_key?("disabledValue"))
            Configuration.invalid if @kind == "enumeration" && @values.empty?
            Configuration.invalid if @values.uniq.size != @values.size || (@units + @values).any? { |v| v.empty? || Default::Controls.matches?(v) }
            Configuration.invalid unless {",", ";", ":", " "}.includes?(@separator)
            Configuration.invalid if secret? && @defaultValue
            Validator.constraints(self)
            if value = @defaultValue
                Configuration.invalid unless valid?(value)
            end
        end

        def secret?
            kind == "secret"
        end

        def valid?(value : String)
            return false if @padding && value.strip.empty?
            Validator.valid?(self, value)
        end
    end
end
