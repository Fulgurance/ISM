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

            ISM::Error.guard do
                unless comments.all? { |c| {"#", ";"}.includes?(c) }
                    Configuration.invalid
                end
                unless forbidden.all? { |c| {"!", ":", "+", "-"}.includes?(c) }
                    Configuration.invalid
                end
                unless separator == (format == "directive" ? "space" : "=")
                    Configuration.invalid
                end
                if @separator == "space"
                    @separator = " "
                end
                unless {"none", "double"}.includes?(quotation)
                    Configuration.invalid
                end
                if format == "assignment" && (quotation != "double" || comments != ["#"] || !caseSensitive)
                    Configuration.invalid
                end
                if flags && !{"directive", "keyvalue"}.includes?(format)
                    Configuration.invalid
                end
                if !sectionCaseSensitive && format != "ini"
                    Configuration.invalid
                end
                if selector && selector != "."
                    Configuration.invalid
                end
                if format != "directive" && (selector || allowEquals || fields["scopes"]? || !forbidden.empty?)
                    Configuration.invalid
                end
                if line = fields["includes"]?
                    Configuration.groups(line.children, %w(keyword)).each do |rule|
                        addKeyword(data, rule, includes)
                    end
                end
                if line = fields["scopes"]?
                    Configuration.groups(line.children, %w(keyword termination editable)).each do |rule|
                        unless Configuration.value(data, rule, "termination") == "nextScope"
                            Configuration.invalid
                        end
                        if Configuration.flag(data, rule, "editable")
                            Configuration.invalid
                        end
                        addKeyword(data, rule, scopes)
                    end
                end
                if firstValueWins && scopes.empty?
                    Configuration.invalid
                end
                if line = fields["blocks"]?
                    rules = Configuration.groups(line.children, %w(opening closing termination nested editable names))

                    unless rules.size == 1 && scopes.empty?
                        Configuration.invalid
                    end

                    rule = rules.first

                    if Configuration.flag(data, rule, "editable")
                        Configuration.invalid
                    end

                    @nested = Configuration.flag(data, rule, "nested")
                    delimiters = {"opening", "closing", "termination"}.map { |k| Configuration.value(data, rule, k) }

                    @tags = delimiters == {"<", ">", "</"} && format == "directive"
                    @braces = delimiters == {"{", "}", nil} && format == "ini"

                    unless tags || braces
                        Configuration.invalid
                    end
                    if list = rule["names"]?
                        unless tags
                            Configuration.invalid
                        end
                        literals(data, list, [] of String).each do |name|
                            unless Default::Keyword.matches?(name) && names.add?(key(name))
                                Configuration.invalid
                            end
                        end
                    end
                end
            end
        end

        private def literals(data, line, fallback)
            unless line
                return fallback
            end

            values = line.children.map { |child| data.scalar(child) }

            if values.empty? || values.uniq.size != values.size
                Configuration.invalid
            end
            values
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def addKeyword(data, rule, target)
            name = Configuration.value(data, rule, "keyword", "")

            unless Default::Keyword.matches?(name) && !reserved?(name)
                Configuration.invalid
            end
            target << key(name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def key(name)
            caseSensitive ? name : name.downcase
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def sectionKey(name)
            sectionCaseSensitive ? name : name.downcase
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def reserved?(name)
            scopes.includes?(key(name)) || includes.includes?(key(name))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def scoped?
            tags || braces || !scopes.empty?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def comment?(text)
            comments.any? { |c| text.starts_with?(c) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
