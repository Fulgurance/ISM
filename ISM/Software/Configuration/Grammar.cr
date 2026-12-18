class ISM::Software::Configuration
    # Descriptors select literal delimiters and boundaries. They cannot supply code.
    class Grammar
        getter comments : Array(String)
        getter caseSensitive : Bool
        getter sectionCaseSensitive : Bool
        getter flags : Bool
        getter allowEquals : Bool
        getter allowEmpty : Bool
        getter firstValueWins : Bool
        getter selector : String?
        getter forbidden : Array(String)
        getter scopes = Set(String).new
        getter includes = Set(String).new
        getter names = Set(String).new
        getter tags = false
        getter braces = false
        getter nested = false
        getter quotation : String
        getter separator : String

        def initialize(data, fields, format)
            @caseSensitive = !fields.has_key?("caseSensitive") || Configuration.flag(data, fields, "caseSensitive")
            @sectionCaseSensitive = !fields.has_key?("sectionCaseSensitive") || Configuration.flag(data, fields, "sectionCaseSensitive")
            @flags = Configuration.flag(data, fields, "flags")
            @allowEquals = Configuration.flag(data, fields, "allowEquals")
            @allowEmpty = !fields.has_key?("allowEmpty") || Configuration.flag(data, fields, "allowEmpty")
            @firstValueWins = Configuration.flag(data, fields, "firstValueWins")
            @selector = Configuration.value(data, fields, "selectorSeparator")
            @comments = literals(data, fields["comments"]?, ["#"])
            @forbidden = literals(data, fields["forbiddenPrefixes"]?, [] of String)
            @quotation = Configuration.value(data, fields, "quotation", format == "assignment" ? "double" : "none")
            @separator = Configuration.value(data, fields, "separator", format == "directive" ? "space" : "=")
            Configuration.invalid unless comments.all? { |c| {"#", ";"}.includes?(c) }
            Configuration.invalid unless forbidden.all? { |c| {"!", ":", "+", "-"}.includes?(c) }
            Configuration.invalid unless separator == (format == "directive" ? "space" : "=")
            @separator = " " if @separator == "space"
            Configuration.invalid unless {"none", "double"}.includes?(quotation)
            Configuration.invalid if format == "assignment" && (quotation != "double" || comments != ["#"] || !caseSensitive)
            Configuration.invalid if flags && !{"directive", "keyvalue"}.includes?(format)
            Configuration.invalid if !sectionCaseSensitive && format != "ini"
            Configuration.invalid if selector && selector != "."
            Configuration.invalid if format != "directive" && (selector || allowEquals || fields["scopes"]? || !forbidden.empty?)
            if line = fields["includes"]?
                Configuration.groups(line.children, %w(keyword)).each do |rule|
                    addKeyword(data, rule, includes)
                end
            end
            if line = fields["scopes"]?
                Configuration.groups(line.children, %w(keyword termination editable)).each do |rule|
                    Configuration.invalid unless Configuration.value(data, rule, "termination") == "nextScope"
                    Configuration.invalid if Configuration.flag(data, rule, "editable")
                    addKeyword(data, rule, scopes)
                end
            end
            Configuration.invalid if firstValueWins && scopes.empty?
            if line = fields["blocks"]?
                rules = Configuration.groups(line.children, %w(opening closing termination nested editable names))
                Configuration.invalid unless rules.size == 1 && scopes.empty?
                rule = rules.first
                Configuration.invalid if Configuration.flag(data, rule, "editable")
                @nested = Configuration.flag(data, rule, "nested")
                delimiters = {"opening", "closing", "termination"}.map { |k| Configuration.value(data, rule, k) }
                @tags = delimiters == {"<", ">", "</"} && format == "directive"
                @braces = delimiters == {"{", "}", nil} && format == "ini"
                Configuration.invalid unless tags || braces
                if list = rule["names"]?
                    Configuration.invalid unless tags
                    literals(data, list, [] of String).each do |name|
                        Configuration.invalid unless Default::Keyword.matches?(name) && names.add?(key(name))
                    end
                end
            end
        end

        private def literals(data, line, fallback)
            return fallback unless line
            values = line.children.map { |child| data.scalar(child) }
            Configuration.invalid if values.empty? || values.uniq.size != values.size
            values
        end

        private def addKeyword(data, rule, target)
            name = Configuration.value(data, rule, "keyword", "")
            Configuration.invalid unless Default::Keyword.matches?(name) && !reserved?(name)
            target << key(name)
        end

        def key(name)
            caseSensitive ? name : name.downcase
        end

        def sectionKey(name)
            sectionCaseSensitive ? name : name.downcase
        end

        def reserved?(name)
            scopes.includes?(key(name)) || includes.includes?(key(name))
        end

        def scoped?
            tags || braces || !scopes.empty?
        end

        def comment?(text)
            comments.any? { |c| text.starts_with?(c) }
        end
    end
end
