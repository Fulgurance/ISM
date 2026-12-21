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

        getter text : String
        getter file : ConfigFile
        @lines : Array(String)
        @boundary : Int32?
        @sections = Hash(String, Int32).new
        @items = Hash(String, Array(Occurrence)).new

        def self.open(file : ConfigFile, text : String)
            case file.format
            when "ini" then Ini.new(file, text)
            when "directive" then Directive.new(file, text)
            when "assignment" then Assignment.new(file, text)
            when "keyvalue" then KeyValue.new(file, text)
            else Configuration.invalid
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def initialize(@file, @text)
            unless text.valid_encoding? && !text.includes?('\0')
                unsafe
            end
            @lines = text.lines(chomp: false)

            ISM::Error.guard do
                section = ""

                @lines.each_with_index do |raw, index|
                    line = raw.chomp
                    body = line.strip

                    if body.empty? || grammar.comment?(body)
                        next
                    end
                    if body.ends_with?('\\')
                        unsafe
                    end
                    unless globalLine?(body, index)
                        next
                    end
                    if file.format == "ini" && body.starts_with?('[')
                        match = /\A\[([^\[\]]+)\]\s*(.*)\z/.match(body) || unsafe

                        unless match[2].empty? || grammar.comment?(match[2])
                            unsafe
                        end
                        name = match[1].strip

                        if name.empty? || grammar.includes.includes?(grammar.key(name.split.first.split('.').first))
                            unsafe
                        end
                        section = grammar.sectionKey(name)

                        if @sections.has_key?(section)
                            unsafe
                        end
                        @sections[section] = index
                        next
                    end
                    if grammar.flags && (bare = /\A([a-zA-Z0-9_-]+)\s*(.*)\z/.match(body)) && (bare[2].empty? || grammar.comment?(bare[2]))
                        if option = file.entries.find { |e| grammar.key(e.keyword) == grammar.key(bare[1]) }
                            unless option.kind == "flag" && occurrences(option).empty?
                                unsafe
                            end
                            suffix = raw[(line.size - line.lstrip.size + bare[1].size)..]
                            @items[identity(option)] = [Occurrence.new(index, "", "true", suffix, false)]
                        end
                        next
                    end
                    parts = split(line)

                    unless parts
                        unsafe
                    end
                    keyword, rest = parts
                    appended = file.format == "assignment" && keyword.ends_with?('+')

                    if appended
                        keyword = keyword.rchop
                    end
                    entry = file.entries.find { |e| grammar.sectionKey(e.section) == section && grammar.key(e.keyword) == grammar.key(keyword) }

                    unless entry
                        next
                    end
                    if entry.kind == "flag" || (entry.operator == "+=") != appended
                        unsafe
                    end
                    item = parseValue(index, rest)

                    if !grammar.allowEmpty && item.value.empty?
                        unsafe
                    end
                    key = identity(entry)
                    (@items[key] ||= Array(Occurrence).new) << item
                    if !entry.multiple && @items[key].size > 1
                        unsafe
                    end
                end
                unless @stack.empty?
                    unsafe
                end
            end
        end

        @stack = Array(String).new
        @conditional = Set(String).new

        protected def grammar
            file.grammar
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def globalLine?(body, index)
            keyword = grammar.key(body.split(/[\s=]/, 2).first)

            if grammar.includes.includes?(keyword) || grammar.forbidden.any? { |prefix| body.starts_with?(prefix) }
                unsafe
            end
            if grammar.scopes.includes?(keyword)
                unless body.matches?(/\A[\w.-]+(?:\s*=\s*|\s+)[^\s=#]/)
                    unsafe
                end
                @boundary ||= index
            end
            if @boundary
                @conditional << keyword
                return false
            end
            if grammar.tags && body.starts_with?('<')
                if closing = /\A<\/([\w.-]+)>\z/.match(body)
                    unless @stack.pop? == grammar.key(closing[1])
                        unsafe
                    end
                elsif opening = /\A<([\w.-]+)(?:\s+[^<>]+)?>\z/.match(body)
                    name = grammar.key(opening[1])

                    unless grammar.names.empty? || grammar.names.includes?(name)
                        unsafe
                    end
                    unless grammar.nested || @stack.empty?
                        unsafe
                    end
                    @stack << name
                else
                    unsafe
                end
                return false
            end
            if grammar.braces
                if delimiter = /\A(?:[\w.-]+\s*=\s*(\{)|(\}))\s*(.*)\z/.match(body)
                    unless delimiter[3].empty? || grammar.comment?(delimiter[3])
                        unsafe
                    end
                    if delimiter[1]?
                        unless grammar.nested || @stack.empty?
                            unsafe
                        end
                        @stack << "{"
                    else
                        unless @stack.pop?
                            unsafe
                        end
                    end
                    return false
                end
                if body.includes?('{') || body.includes?('}') || (!@stack.empty? && body.starts_with?('['))
                    unsafe
                end
            end
            if grammar.selector && keyword.includes?('.') && !file.entries.any? { |e| grammar.key(e.keyword) == keyword }
                if body.matches?(/\A[\w*,;.!-]+\.[\w*,;.!-]+\s+\S/)
                    return false
                end
            end
            @stack.empty?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def unsafe : NoReturn
            raise ArgumentError.new(Default::Unsupported)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected abstract def split(line : String) : Tuple(String, String)?

        private def identity(entry)
            "#{entry.section}\0#{entry.keyword}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def parseValue(index, rest)
            raw = @lines[index]
            before = raw.chomp[0, raw.chomp.size - rest.size]

            if grammar.comment?(rest)
                unsafe
            end
            quote = rest[0]?

            if quote == '"' || quote == '\''
                last = rest.index(quote.not_nil!, 1) || unsafe
                value = rest[1...last]
                trailing = rest[(last + 1)..]

                unless trailing.strip.empty? || (trailing != trailing.lstrip && grammar.comment?(trailing.lstrip))
                    unsafe
                end
                if value.includes?('\\')
                    unsafe
                end
                return Occurrence.new(index, before + quote.to_s, value, raw[(before.size + last)..], true)
            end
            comment = grammar.comments.compact_map { |marker| rest.index(marker == "#" ? /\s#/ : /\s;/) }.min? || rest.size
            value = rest[0...comment].rstrip

            if value.includes?('"') || value.includes?('\'') || value.includes?('\\')
                unsafe
            end
            Occurrence.new(index, before, value, raw[(before.size + value.size)..], false)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def occurrences(entry)
            @items[identity(entry)]? || Array(Occurrence).new
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def validate
            file.entries.each do |entry|
                occurrences(entry).each { |item| 
                    unless entry.valid?(item.value)
                        raise ArgumentError.new(Default::InvalidValue % entry.keyword)
                    end
                 }
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def encode(entry, value, quoted = false)
            unless entry.valid?(value)
                raise ArgumentError.new(Default::InvalidValue % entry.keyword)
            end
            if value.includes?('"') || value.includes?('\'') || value.includes?('\\')
                unsafe
            end
            if !grammar.allowEmpty && value.empty?
                unsafe
            end
            if grammar.braces && (value.includes?('{') || value.includes?('}'))
                unsafe
            end
            if file.format == "assignment"
                if value.includes?('$') || value.includes?('`')
                    unsafe
                end
            end
            if grammar.quotation == "double"
                return quoted ? value : %("#{value}")
            end
            if !quoted && (value != value.strip || value.includes?('#') || value.includes?(';'))
                unsafe
            end
            value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def change(entry : Entry, value : String?, occurrence = 0)
            if grammar.firstValueWins && value && occurrences(entry).empty? && @conditional.includes?(grammar.key(entry.keyword))
                raise ArgumentError.new(Default::Shadow % entry.keyword)
            end
            # Keep adjacent list appends from joining two words into one.
            if value && entry.padding
                unless entry.valid?(value)
                    unsafe
                end
                value = " #{value.strip} "
            end
            if entry.kind == "flag" && value
                unless entry.valid?(value)
                    unsafe
                end
                if value == "false"
                    value = nil
                end
            end
            lines = @lines.dup
            list = occurrences(entry)

            if item = list[occurrence]?
                if value
                    unless entry.kind == "flag"
                        lines[item.index] = item.before + encode(entry, value, item.quoted) + item.after
                    end
                else
                    suffix = item.quoted ? item.after[1..] : item.after
                    suffix.strip.empty? ? lines.delete_at(item.index) : (lines[item.index] = suffix)
                end
            elsif value
                unless occurrence == list.size && (entry.multiple || list.empty?)
                    unsafe
                end
                newline = text.includes?("\r\n") ? "\r\n" : "\n"
                start = 0

                unless entry.section.empty?
                    unless @sections.has_key?(grammar.sectionKey(entry.section))
                        if !lines.empty? && !lines.last.ends_with?('\n')
                            lines << newline
                        end
                        lines << "[#{entry.section}]#{newline}"
                    end
                    start = (@sections[grammar.sectionKey(entry.section)]? || lines.size - 1) + 1
                end
                pos = @sections.values.find { |line| line >= start } || @boundary || lines.size
                separator = entry.operator == "+=" ? "+=" : grammar.separator
                assignment = entry.kind == "flag" ? entry.keyword : "#{entry.keyword}#{separator}#{encode(entry, value)}"
                lines.insert(pos, "#{assignment}#{newline}")
                if pos > 0 && !lines[pos - 1].ends_with?('\n')
                    lines.insert(pos, newline)
                end
            end
            candidate = Parser.open(file, lines.join)
            expected = list.map(&.value)

            if value
                occurrence == expected.size ? expected << value : (expected[occurrence] = value)
            elsif !expected.empty?
                expected.delete_at(occurrence)
            end
            unless candidate.occurrences(entry).map(&.value) == expected
                unsafe
            end
            candidate
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def emptyGenerated?
            text.lines.all? { |line| line.strip.empty? || (file.format == "ini" && file.entries.any? { |e| !e.section.empty? && line == "[#{e.section}]" }) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
