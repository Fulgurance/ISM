module ISM

    module Core

        module Terminal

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
                result = LibC.deviceControl(fd: descriptor, request: LibC::ULong.new(Default::SizeRequest), argument: pointerof(size))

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

        end
    end
end
