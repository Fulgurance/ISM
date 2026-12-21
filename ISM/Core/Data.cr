module ISM

    module Core

        class Data

            module Default

                Indentation = "    "
                Section = /\A[A-Z][A-Z0-9_]*\z/
                InvalidData = "%s:%d: %s"
                ControlCharacter = /[[:cntrl:]]/
                Entry = "ENTRY"
                Key = "KEY"
                Value = "VALUE"

            end

            # Patch descriptors use joined field names such as STRIPLEVEL.
            annotation JoinedFields
            end

            annotation Ignore
            end

            struct Line

                getter text : String
                getter number : Int32
                getter children = Array(Line).new

                def initialize(@text, @number)
                end

            end

            class ParseError < ArgumentError
            end

            # Makes instance variables available to the typed reader and writer.
            module Exportable

                module ClassMethods
                    def readData(path : String)
                        return fromData(File.read(path), path)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                    def fromData(content : String, source : String)
                        return fromData(Data.parse(content: content, source: source))
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                    def fromData(document : Data)
                        object = new
                        object.loadData(document)
                        return object
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

                macro included
                    extend ISM::Core::Data::Exportable::ClassMethods
                end

                # Loads directly into instance variables, including read-only fields.
                protected def loadData(document : Data)
                    {% for field in @type.instance_vars %}
                        {% unless field.annotation(Data::Ignore) %}
                            entry = document.section(name: {{@type.annotation(Data::JoinedFields) ? field.name.stringify.upcase : field.name.underscore.upcase.stringify}})
                            if entry
                                @{{field.name}} = document.decode(entry, {{field.type}})
                            end
                        {% end %}
                    {% end %}
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def writeData(io : IO, depth : Int32 = 0)
                    {% for field in @type.instance_vars %}
                        {% unless field.annotation(Data::Ignore) %}
                            Data.writeField(io, {{@type.annotation(Data::JoinedFields) ? field.name.stringify.upcase : field.name.underscore.upcase.stringify}}, @{{field.name}}, depth)
                        {% end %}
                    {% end %}
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def toData : String
                    return String.build do |io|
                        writeData(io)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

            getter lines : Array(Line)

            def initialize(@lines : Array(Line), @source : String)
            end

            # Reads four-space levels and preserves each scalar's original line number.
            def self.parse(content : String, source : String) : Data
                roots = Array(Line).new
                parents = Array(Line).new

                content.each_line.with_index(1) do |raw, number|
                    line = raw.rstrip('\n').rstrip('\r')

                    if line.strip.empty?
                        next
                    end

                    text = line.lstrip(' ')
                    spaces = line.bytesize - text.bytesize
                    depth = spaces // Default::Indentation.size

                    if spaces % Default::Indentation.size != 0 || depth > parents.size || text.starts_with?('\t')
                        raise ParseError.new(Default::InvalidData % {source, number, "Invalid indentation"})
                    end

                    entry = Line.new(text: text, number: number)

                    if depth == 0
                        roots << entry
                    else
                        parents[depth - 1].children << entry
                    end

                    # Discard completed levels without allocating an array of removed entries.
                    while parents.size > depth
                        parents.pop
                    end

                    parents << entry
                end

                return new(lines: roots, source: source)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def validateSections(*names : String)
                @lines.each do |entry|
                    unless names.includes?(entry.text)
                        invalid(entry, "Unknown section #{entry.text.inspect}")
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def section(name : String) : Line?
                found = nil

                @lines.each do |entry|
                    if !Default::Section.matches?(entry.text)
                        invalid(entry, "Invalid section #{entry.text.inspect}")
                    end

                    if entry.text == name
                        if found
                            invalid(entry, "Repeated section #{name}")
                        end
                        found = entry
                    end
                end
                return found
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : String.class) : String
                return scalar(singleValue(entry))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : (String | Nil).class)
                if entry.children.empty?
                    return nil
                end
                return decode(entry, String)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : Bool.class) : Bool
                case singleValue(entry).text
                when "true"
                    return true
                when "false"
                    return false
                end
                invalid(entry, "Expected true or false")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : Int32.class) : Int32
                return singleValue(entry).text.to_i32? || invalid(entry, "Expected an integer")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : Array(T).class) forall T
                {% if T == String %}
                    return entry.children.map { |child| scalar(child) }
                {% else %}
                    return entry.children.map do |child|
                        if child.text != Default::Entry
                            invalid(child, "Expected ENTRY")
                        end
                        T.fromData(Data.new(child.children, @source))
                    end
                {% end %}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : Hash(String, T).class) forall T
                result = Hash(String, T).new

                entry.children.each do |child|
                    if child.text != Default::Entry
                        invalid(child, "Expected ENTRY")
                    end
                    document = Data.new(child.children, @source)
                    key = document.section(name: Default::Key) || invalid(child, "Missing KEY")
                    value = document.section(name: Default::Value) || invalid(child, "Missing VALUE")
                    name = decode(key, String)

                    if result.has_key?(name)
                        invalid(key, "Repeated key #{name.inspect}")
                    end
                    result[name] = decode(value, T)
                end
                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def decode(entry : Line, type : T.class) forall T
                return T.fromData(Data.new(entry.children, @source))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def singleValue(entry : Line) : Line
                if entry.children.size != 1
                    invalid(entry, "Expected one value")
                end
                return entry.children.first
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Quoting only changes how the scalar is written, including exact whitespace.
            def scalar(entry : Line) : String
                unless entry.children.empty?
                    invalid(entry, "Unexpected nested value")
                end
                text = entry.text

                unless text.starts_with?('"')
                    return text.rstrip
                end

                unless text.ends_with?('"') && text.size > 1
                    invalid(entry, "Unterminated quoted value")
                end
                return String.build do |output|
                    escaped = false
                    hexDigits = nil

                    text[1...-1].each_char do |character|
                        if digits = hexDigits
                            digits += character
                            if digits.size == 2
                                code = digits.to_i?(16)

                                unless code && code <= 127
                                    invalid(entry, "Invalid hexadecimal escape")
                                end
                                output << code.chr
                                hexDigits = nil
                            else
                                hexDigits = digits
                            end
                        elsif escaped
                            case character
                            when 'n'; output << '\n'
                            when 'r'; output << '\r'
                            when 't'; output << '\t'
                            when 'x'; hexDigits = String.new
                            when '\\', '"'; output << character
                            else; invalid(entry, "Invalid escape")
                            end
                            escaped = false
                        elsif character == '\\'
                            escaped = true
                        elsif character == '"'
                            invalid(entry, "Unexpected quote")
                        else
                            output << character
                        end
                    end
                    if escaped || hexDigits
                        invalid(entry, "Incomplete escape")
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def invalid(entry : Line, message : String) : NoReturn
                raise ParseError.new(Default::InvalidData % {@source, entry.number, message})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.encodeScalar(value : String) : String
                if value.empty? || value != value.strip || value.starts_with?('"') || Default::ControlCharacter.matches?(value)
                    return String.build do |io|
                        io << '"'
                        value.each_char do |character|
                            case character
                            when '\\'; io << "\\\\"
                            when 34.chr; io << 92.chr << 34.chr
                            when '\n'; io << "\\n"
                            when '\r'; io << "\\r"
                            when '\t'; io << "\\t"
                            else
                                if character.ord < 32 || character.ord == 127
                                    io << "\\x" << character.ord.to_s(16).rjust(2, '0')
                                else
                                    io << character
                                end
                            end
                        end
                        io << '"'
                    end
                end
                return value
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.line(io : IO, text : String, depth : Int32)
                io << Default::Indentation * depth << text << '\n'
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.writeField(io : IO, name : String, value, depth : Int32 = 0)
                if !value.nil?
                    line(io, name, depth)
                    writeValue(io, value, depth + 1)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.writeValue(io : IO, value : String, depth : Int32)
                line(io, encodeScalar(value), depth)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.writeValue(io : IO, value : Bool | Int32, depth : Int32)
                line(io, value.to_s, depth)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.writeValue(io : IO, values : Array(T), depth : Int32) forall T
                {% if T == String %}
                    values.each { |value| writeValue(io, value, depth) }
                {% else %}
                    values.each_with_index do |value, index|
                        io.puts if index > 0
                        line(io, Default::Entry, depth)
                        value.writeData(io, depth + 1)
                    end
                {% end %}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.writeValue(io : IO, values : Hash(String, T), depth : Int32) forall T
                values.each_with_index do |(key, value), index|
                    if index > 0
                        io.puts
                    end
                    line(io, Default::Entry, depth)
                    writeField(io, Default::Key, key, depth + 1)
                    writeField(io, Default::Value, value, depth + 1)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.writeValue(io : IO, value, depth : Int32)
                value.writeData(io, depth)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
