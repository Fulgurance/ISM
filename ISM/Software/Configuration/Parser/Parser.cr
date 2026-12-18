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
        end

        def initialize(@file, @text)
            unsafe unless text.valid_encoding? && !text.includes?('\0')
            @lines = text.lines(chomp: false)
            section = ""
            @lines.each_with_index do |raw, index|
                line = raw.chomp
                body = line.strip
                next if body.empty? || grammar.comment?(body)
                unsafe if body.ends_with?('\\')
                next unless globalLine?(body, index)
                if file.format == "ini" && body.starts_with?('[')
                    match = /\A\[([^\[\]]+)\]\s*(.*)\z/.match(body) || unsafe
                    unsafe unless match[2].empty? || grammar.comment?(match[2])
                    name = match[1].strip
                    unsafe if name.empty? || grammar.includes.includes?(grammar.key(name.split.first.split('.').first))
                    section = grammar.sectionKey(name)
                    unsafe if @sections.has_key?(section)
                    @sections[section] = index
                    next
                end
                if grammar.flags && (bare = /\A([a-zA-Z0-9_-]+)\s*(.*)\z/.match(body)) && (bare[2].empty? || grammar.comment?(bare[2]))
                    if option = file.entries.find { |e| grammar.key(e.keyword) == grammar.key(bare[1]) }
                        unsafe unless option.kind == "flag" && occurrences(option).empty?
                        suffix = raw[(line.size - line.lstrip.size + bare[1].size)..]
                        @items[identity(option)] = [Occurrence.new(index, "", "true", suffix, false)]
                    end
                    next
                end
                parts = split(line)
                unsafe unless parts
                keyword, rest = parts
                appended = file.format == "assignment" && keyword.ends_with?('+')
                keyword = keyword.rchop if appended
                entry = file.entries.find { |e| grammar.sectionKey(e.section) == section && grammar.key(e.keyword) == grammar.key(keyword) }
                next unless entry
                unsafe if entry.kind == "flag" || (entry.operator == "+=") != appended
                item = parseValue(index, rest)
                unsafe if !grammar.allowEmpty && item.value.empty?
                key = identity(entry)
                (@items[key] ||= Array(Occurrence).new) << item
                unsafe if !entry.multiple && @items[key].size > 1
            end
            unsafe unless @stack.empty?
        end

        @stack = Array(String).new
        @conditional = Set(String).new

        protected def grammar
            file.grammar
        end

        private def globalLine?(body, index)
            keyword = grammar.key(body.split(/[\s=]/, 2).first)
            unsafe if grammar.includes.includes?(keyword) || grammar.forbidden.any? { |prefix| body.starts_with?(prefix) }
            if grammar.scopes.includes?(keyword)
                unsafe unless body.matches?(/\A[\w.-]+(?:\s*=\s*|\s+)[^\s=#]/)
                @boundary ||= index
            end
            if @boundary
                @conditional << keyword
                return false
            end
            if grammar.tags && body.starts_with?('<')
                if closing = /\A<\/([\w.-]+)>\z/.match(body)
                    unsafe unless @stack.pop? == grammar.key(closing[1])
                elsif opening = /\A<([\w.-]+)(?:\s+[^<>]+)?>\z/.match(body)
                    name = grammar.key(opening[1])
                    unsafe unless grammar.names.empty? || grammar.names.includes?(name)
                    unsafe unless grammar.nested || @stack.empty?
                    @stack << name
                else
                    unsafe
                end
                return false
            end
            if grammar.braces
                if delimiter = /\A(?:[\w.-]+\s*=\s*(\{)|(\}))\s*(.*)\z/.match(body)
                    unsafe unless delimiter[3].empty? || grammar.comment?(delimiter[3])
                    if delimiter[1]?
                        unsafe unless grammar.nested || @stack.empty?
                        @stack << "{"
                    else
                        unsafe unless @stack.pop?
                    end
                    return false
                end
                unsafe if body.includes?('{') || body.includes?('}') || (!@stack.empty? && body.starts_with?('['))
            end
            if grammar.selector && keyword.includes?('.') && !file.entries.any? { |e| grammar.key(e.keyword) == keyword }
                return false if body.matches?(/\A[\w*,;.!-]+\.[\w*,;.!-]+\s+\S/)
            end
            @stack.empty?
        end

        protected def unsafe : NoReturn
            raise ArgumentError.new(Default::Unsupported)
        end

        protected abstract def split(line : String) : Tuple(String, String)?

        private def identity(entry)
            "#{entry.section}\0#{entry.keyword}"
        end

        private def parseValue(index, rest)
            raw = @lines[index]
            before = raw.chomp[0, raw.chomp.size - rest.size]
            unsafe if grammar.comment?(rest)
            quote = rest[0]?
            if quote == '"' || quote == '\''
                last = rest.index(quote.not_nil!, 1) || unsafe
                value = rest[1...last]
                trailing = rest[(last + 1)..]
                unsafe unless trailing.strip.empty? || (trailing != trailing.lstrip && grammar.comment?(trailing.lstrip))
                unsafe if value.includes?('\\')
                return Occurrence.new(index, before + quote.to_s, value, raw[(before.size + last)..], true)
            end
            comment = grammar.comments.compact_map { |marker| rest.index(marker == "#" ? /\s#/ : /\s;/) }.min? || rest.size
            value = rest[0...comment].rstrip
            unsafe if value.includes?('"') || value.includes?('\'') || value.includes?('\\')
            Occurrence.new(index, before, value, raw[(before.size + value.size)..], false)
        end

        def occurrences(entry)
            @items[identity(entry)]? || Array(Occurrence).new
        end

        def validate
            file.entries.each do |entry|
                occurrences(entry).each { |item| raise ArgumentError.new(Default::InvalidValue % entry.keyword) unless entry.valid?(item.value) }
            end
        end

        private def encode(entry, value, quoted = false)
            raise ArgumentError.new(Default::InvalidValue % entry.keyword) unless entry.valid?(value)
            unsafe if value.includes?('"') || value.includes?('\'') || value.includes?('\\')
            unsafe if !grammar.allowEmpty && value.empty?
            unsafe if grammar.braces && (value.includes?('{') || value.includes?('}'))
            if file.format == "assignment"
                unsafe if value.includes?('$') || value.includes?('`')
            end
            if grammar.quotation == "double"
                return quoted ? value : %("#{value}")
            end
            unsafe if !quoted && (value != value.strip || value.includes?('#') || value.includes?(';'))
            value
        end

        def change(entry : Entry, value : String?, occurrence = 0)
            if grammar.firstValueWins && value && occurrences(entry).empty? && @conditional.includes?(grammar.key(entry.keyword))
                raise ArgumentError.new(Default::Shadow % entry.keyword)
            end
            # Keep adjacent list appends from joining two words into one.
            if value && entry.padding
                unsafe unless entry.valid?(value)
                value = " #{value.strip} "
            end
            if entry.kind == "flag" && value
                unsafe unless entry.valid?(value)
                value = nil if value == "false"
            end
            lines = @lines.dup
            list = occurrences(entry)
            if item = list[occurrence]?
                if value
                    lines[item.index] = item.before + encode(entry, value, item.quoted) + item.after unless entry.kind == "flag"
                else
                    suffix = item.quoted ? item.after[1..] : item.after
                    suffix.strip.empty? ? lines.delete_at(item.index) : (lines[item.index] = suffix)
                end
            elsif value
                unsafe unless occurrence == list.size && (entry.multiple || list.empty?)
                newline = text.includes?("\r\n") ? "\r\n" : "\n"
                start = 0
                unless entry.section.empty?
                    unless @sections.has_key?(grammar.sectionKey(entry.section))
                        lines << newline if !lines.empty? && !lines.last.ends_with?('\n')
                        lines << "[#{entry.section}]#{newline}"
                    end
                    start = (@sections[grammar.sectionKey(entry.section)]? || lines.size - 1) + 1
                end
                pos = @sections.values.find { |line| line >= start } || @boundary || lines.size
                separator = entry.operator == "+=" ? "+=" : grammar.separator
                assignment = entry.kind == "flag" ? entry.keyword : "#{entry.keyword}#{separator}#{encode(entry, value)}"
                lines.insert(pos, "#{assignment}#{newline}")
                lines.insert(pos, newline) if pos > 0 && !lines[pos - 1].ends_with?('\n')
            end
            candidate = Parser.open(file, lines.join)
            expected = list.map(&.value)
            if value
                occurrence == expected.size ? expected << value : (expected[occurrence] = value)
            elsif !expected.empty?
                expected.delete_at(occurrence)
            end
            unsafe unless candidate.occurrences(entry).map(&.value) == expected
            candidate
        end

        def emptyGenerated?
            text.lines.all? { |line| line.strip.empty? || (file.format == "ini" && file.entries.any? { |e| !e.section.empty? && line == "[#{e.section}]" }) }
        end
    end
end
