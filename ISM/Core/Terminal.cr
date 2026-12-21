module ISM

    module Core

        module Terminal

            module Default

                Name = ENV.fetch("TERM", "").downcase
                ColourMode = ENV.fetch("COLORTERM", "").downcase
                Console = Name == "linux" || Name.starts_with?("linux-")
                Limited = {"", "dumb", "unknown", "cons25", "emacs"}.includes?(Name)
                Interactive = STDOUT.tty?
                Animated = Interactive && !Limited
                TrueColour = !Console && !Limited && ({"truecolor", "24bit"}.includes?(ColourMode) ||
                    Name.ends_with?("-direct") || Name.includes?("truecolor") || ENV.has_key?("KONSOLE_VERSION"))
                Indexed = !Console && !TrueColour && Name.includes?("256color")
                TitleTerminals = {"xterm", "rxvt", "konsole", "screen", "tmux", "alacritty", "kitty", "foot", "wezterm"}
                Locale = {"LC_ALL", "LC_CTYPE", "LANG"}.map { |name| ENV.fetch(name, "") }.find { |value| !value.empty? } || "C"
                Unicode = Locale.downcase.delete('-').includes?("utf8")
                Ellipsis = Unicode && !Limited && !Console ? "…" : "."
                Marker = Unicode && !Limited && !Console ? "■" : "*"
                Columns = 80
                Rows = 24
                {% if flag?(:powerpc64) || flag?(:ppc64) || flag?(:ppc64le) %}
                    SizeRequest = 0x40087468_u64
                {% else %}
                    SizeRequest = 0x5413_u64
                {% end %}
                # Linux LC_CTYPE_MASK. Keep one immutable locale for the process lifetime.
                CharacterLocale = LibC.terminalLocale(1, "C.UTF-8", Pointer(Void).null)

            end

            def self.isInteractive : Bool
                return Default::Interactive
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.isLinuxConsole : Bool
                return Default::Console
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.supportsUnicode : Bool
                return Default::Unicode
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.supportsTrueColour : Bool
                return Default::TrueColour
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.supports256Colours : Bool
                return Default::Indexed || Default::TrueColour
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.supportsAnimation : Bool
                return Default::Animated
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.supportsTerminalTitle : Bool
                return (supportsAnimation || forwardedProgress) && Default::TitleTerminals.any? { |name| Default::Name.starts_with?(name) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # A generated task writes to the parent's pipe. Forward download progress and titles only for a capable parent.
            class_property forwardedProgress = false

            # Read dimensions on every refresh. A task pipe can use its controlling terminal instead.
            def self.terminalSize : Tuple(Int32, Int32)
                if forwardedProgress && !isInteractive
                    return File.open("/dev/tty") { |terminal| dimensions(descriptor: terminal.fd) }
                end

                return dimensions(descriptor: STDOUT.fd)
            rescue exception : IO::Error
                return {Default::Columns, Default::Rows}
            end

            private def self.dimensions(descriptor : Int32) : Tuple(Int32, Int32)
                size = LibC::TerminalWindowSize.new
                result = LibC.terminal_ioctl(descriptor, LibC::ULong.new(Default::SizeRequest), pointerof(size))

                if result == 0 && size.columns > 0 && size.rows > 0
                    return {size.columns.to_i, size.rows.to_i}
                end

                return {Default::Columns, Default::Rows}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Measure plain text before adding colour. Combining marks share their base cell.
            def self.displayWidth(text : String) : Int32
                if text.ascii_only?
                    return text.bytesize
                end

                return text.each_grapheme.sum { |cluster| clusterWidth(text: cluster.to_s) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Use libc on this thread only. Joined emoji normally share one wide cell.
            private def self.clusterWidth(text : String) : Int32
                if text.ascii_only?
                    return text.bytesize
                end

                if Default::CharacterLocale.null?
                    return 2
                end

                previous = LibC.terminalUseLocale(Default::CharacterLocale)

                begin
                    width = 0

                    text.each_char do |character|
                        cells = LibC.terminalCellWidth(character.ord)
                        width = Math.max(width, cells)

                        if character.ord == 0xfe0f || (0x1f1e6..0x1f1ff).includes?(character.ord)
                            width = 2
                        end
                    end

                    return width
                ensure
                    LibC.terminalUseLocale(previous)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Fit complete graphemes into a row. For example, "A界" needs three columns.
            def self.fit(text : String, width : Int32) : String
                if width <= 0
                    return ""
                end

                if text.ascii_only?
                    return text[0, width]
                end

                remaining = width

                return String.build do |output|
                    text.each_grapheme do |cluster|
                        segment = cluster.to_s
                        remaining -= clusterWidth(text: segment)
                        if remaining < 0
                            break
                        end

                        output << segment
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Pad with spaces after clipping so a wide filename cannot wrap the pane.
            def self.padded(text : String, width : Int32) : String
                line = fit(text: text, width: width)
                return "#{line}#{" " * Math.max(0, width - displayWidth(text: line))}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Use separate stream state for coloured logs and plain redirected output.
            # Work in bytes so a split UTF-8 sequence survives unchanged.
            class OutputFilter

                module Default

                    StyleLimit = 96
                    Reset = "\e[0m"
                    SequenceStart = "\e["
                    Style = /\A(?:(?:0|1|3|4|22|23|24|[34][0-7]|39|49|9[0-7]|10[0-7]|[34]8;(?:5;\d{1,3}|2;\d{1,3};\d{1,3};\d{1,3}))(?:;|\z))*\z/

                    enum State : UInt8
                        Text
                        Escape
                        Control
                        Title
                        Terminator
                    end

                end

                @state = Default::State::Text
                @afterReturn = false

                @parameters = IO::Memory.new
                @validStyle = false
                @styled = false

                def initialize(@preserveStyles : Bool = false)
                end

                def finish : String
                    return @styled ? Default::Reset : String.new
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def filter(text : String) : String
                    if @state.text? && !@afterReturn && !text.to_slice.any? { |byte| control?(byte: byte) }
                        return text
                    end

                    return String.build do |output|
                        text.each_byte do |byte|
                            if byte == 10 || byte == 13
                                if !@afterReturn || byte != 10
                                    output << '\n'
                                end

                                @afterReturn = byte == 13
                                @state = Default::State::Text
                            elsif @state.text? && byte != 27
                                unless control?(byte: byte)
                                    output.write_byte(byte)
                                end
                                @afterReturn = false
                            else
                                advance(byte: byte, output: output)
                            end
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def control?(byte : UInt8) : Bool
                    return (byte < 32 && byte != 9 && byte != 10) || byte == 127
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # CSI ends with a final byte. OSC ends with a bell or a string terminator.
                private def advance(byte : UInt8, output : IO)
                    case @state
                    when .text?
                        @state = Default::State::Escape
                    when .escape?
                        case byte
                        when '['.ord
                            @parameters.clear
                            @validStyle = @preserveStyles
                            @state = Default::State::Control
                        when ']'.ord, 'P'.ord, '_'.ord, '^'.ord, 'X'.ord
                            @state = Default::State::Title
                        else
                            @state = Default::State::Text
                        end
                    when .control?
                        if byte >= 64 && byte <= 126
                            if @validStyle && byte == 'm'.ord
                                parameters = @parameters.to_s

                                if Default::Style.matches?(parameters)
                                    output << Default::SequenceStart << parameters << 'm'
                                    @styled = !parameters.empty? && parameters != "0"
                                end
                            end
                            @state = Default::State::Text
                        elsif @validStyle && @parameters.size < Default::StyleLimit && (byte.in?(48..57) || byte == ';'.ord)
                            @parameters.write_byte(byte)
                        else
                            @validStyle = false
                        end
                    when .title?
                        if byte == 7
                            @state = Default::State::Text
                        elsif byte == 27
                            @state = Default::State::Terminator
                        end
                    when .terminator?
                        @state = Default::State::Text
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
