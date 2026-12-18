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
                next if body.empty? || body.starts_with?('#') || (file.format.in?({"ini", "keyvalue"}) && body.starts_with?(';'))
                unsafe if body.ends_with?('\\')
                if file.format == "ini" && body.starts_with?('[')
                    match = /\A\[([^\[\]]+)\]\s*(?:[;#].*)?\z/.match(body) || unsafe
                    section = match[1].strip
                    unsafe if section.empty? || @sections.has_key?(section) || section.downcase.starts_with?("include")
                    unsafe if file.entries.any? { |e| e.section != section && e.section.downcase == section.downcase }
                    @sections[section] = index
                    next
                end
                unsafe if body.matches?(/\A(?:include(?:dir|if)?|match|host|source|\.)(?:\s|=|$)/i)
                parts = split(line)
                unless parts
                    unsafe unless file.format == "directive" && body.matches?(/\A[A-Za-z0-9_-]+\z/) && !file.entries.any? { |e| e.keyword.downcase == body.downcase }
                    next
                end
                keyword, rest = parts
                if file.format == "assignment" && keyword.ends_with?('+')
                    unsafe if file.entries.any? { |e| e.keyword == keyword.rchop }
                    next
                end
                entry = file.entries.find { |e| e.section == section && e.keyword.downcase == keyword.downcase }
                next unless entry
                unsafe if keyword != entry.keyword && file.format != "directive"
                item = parseValue(index, rest)
                key = identity(entry)
                (@items[key] ||= Array(Occurrence).new) << item
                unsafe if !entry.multiple && @items[key].size > 1
            end
        end

        protected def unsafe : NoReturn
            raise ArgumentError.new(Default::Unsupported)
        end

        protected abstract def split(line : String) : Tuple(String, String)?
        protected abstract def joiner : String

        private def identity(entry)
            "#{entry.section}\0#{entry.keyword}"
        end

        private def parseValue(index, rest)
            raw = @lines[index]
            before = raw.chomp[0, raw.chomp.size - rest.size]
            unsafe if rest.starts_with?('#') || rest.starts_with?(';')
            quote = rest[0]?
            if quote == '"' || quote == '\''
                last = rest.index(quote.not_nil!, 1) || unsafe
                value = rest[1...last]
                trailing = rest[(last + 1)..]
                unsafe unless trailing.strip.empty? || trailing.matches?(/\A\s+[#;]/)
                unsafe if value.includes?('\\')
                return Occurrence.new(index, before + quote.to_s, value, raw[(before.size + last)..], true)
            end
            comment = rest.index(/\s[#;]/) || rest.size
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
            if file.format == "assignment"
                unsafe if value.includes?('$') || value.includes?('`')
                return quoted ? value : %("#{value}")
            end
            unsafe if !quoted && (value != value.strip || value.includes?('#') || value.includes?(';'))
            value
        end

        def change(entry : Entry, value : String?, occurrence = 0)
            lines = @lines.dup
            list = occurrences(entry)
            if item = list[occurrence]?
                if value
                    lines[item.index] = item.before + encode(entry, value, item.quoted) + item.after
                else
                    suffix = item.quoted ? item.after[1..] : item.after
                    suffix.strip.empty? ? lines.delete_at(item.index) : (lines[item.index] = suffix)
                end
            elsif value
                unsafe unless occurrence == list.size && (entry.multiple || list.empty?)
                newline = text.includes?("\r\n") ? "\r\n" : "\n"
                start = 0
                unless entry.section.empty?
                    unless @sections.has_key?(entry.section)
                        lines << newline if !lines.empty? && !lines.last.ends_with?('\n')
                        lines << "[#{entry.section}]#{newline}"
                    end
                    start = (@sections[entry.section]? || lines.size - 1) + 1
                end
                pos = @sections.values.find { |line| line >= start } || lines.size
                lines.insert(pos, "#{entry.keyword}#{joiner}#{encode(entry, value)}#{newline}")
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
