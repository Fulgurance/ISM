module ISM
    module Core
        module Terminal
            # Use separate stream state for coloured logs and plain redirected output.
            # Work in bytes so a split UTF-8 sequence survives unchanged.
            class OutputFilter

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
