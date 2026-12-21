module ISM

    class CommandLine

        class Option

            module Default

                Padding = "  "
                Indent = "    "
                Usage = "Usage"
                Example = "Example"
                Examples = "Examples"
                Commands = "Commands:"
                UnknownArgument = "Unknown argument %s"
                Placeholder = /\[[^\]]+\]/

            end

            getter shortText : String
            getter longText : String
            getter description : String
            getter options : Array(CommandLine::Option)
            getter optionalSubject : Bool
            getter subjectFirst : Bool
            getter minimumArguments : Int32
            getter multiple : Bool

            def initialize(@shortText, @longText, @description, @options = Array(CommandLine::Option).new,
                           *, @usage : String, @examples : Array(String), @minimumArguments = 0,
                           @multiple = false, @subjectFirst = false, @optionalSubject = false)
            end

            def start
                showHelp
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Match the spelling used in the menu, including short forms such as -se.
            def matches(argument : String) : Bool
                return argument == @shortText || argument == @longText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Print the same layout for a missing value and an explicit help request.
            # Example: both "software search" and "help software search" show the search guide.
            def showHelp
                puts
                showDescription(text: @description, prefix: Default::Padding, columns: Core::Notification.outputTerminalSize.first)
                showUsage
                showExamples
                showAvailableOptions
                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def showUsage
                puts
                puts "  #{Default::Usage}".colorize(Core::Colour::Default::Green)
                print "      "
                offset = 0

                @usage.scan(Default::Placeholder) do |match|
                    print @usage[offset...match.begin(0)].colorize(Core::Colour::Default::White)
                    print match[0][1...-1].colorize(Core::Colour::Default::Purple)
                    offset = match.end(0)
                end
                puts @usage[offset..].colorize(Core::Colour::Default::White)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def showExamples
                puts
                puts "  #{@examples.size == 1 ? Default::Example : Default::Examples}".colorize(Core::Colour::Default::Green)
                prefix = @usage.split('[').first.rstrip

                @examples.each do |example|
                    print "      "
                    if example.starts_with?(prefix)
                        print prefix.colorize(Core::Colour::Default::White)
                        example = example.lchop(prefix)
                    end
                    example.split(/(@[^ :]+:|-[0-9]+(?:\.[0-9]+)+(?:-r[0-9]+)?)/).each_with_index do |part, i|
                        print part.colorize(i.odd? ? Core::Colour::Default::SoftRed : Core::Colour::Default::Green)
                    end
                    puts
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Calculate the column widths from the visible command names only.
            private def showAvailableOptions
                if @options.empty?
                    return
                end

                columns = Core::Notification.outputTerminalSize.first
                shortWidth = @options.max_of { |option| option.shortText.size }
                longWidth = @options.max_of { |option| option.longText.size }
                puts
                puts "#{Default::Indent}#{Default::Commands}".colorize(Core::Colour::Default::White)

                @options.each do |option|
                    shortName = option.shortText.ljust(shortWidth)
                    longName = option.longText.ljust(longWidth)
                    prefix = "#{Default::Indent}#{shortName}#{Default::Padding}#{longName}#{Default::Padding}"
                    showDescription(text: option.description, prefix: prefix, columns: columns)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Align wrapped descriptions under the first word. Stack them on narrow terminals.
            private def showDescription(text : String, prefix : String, columns : Int32)
                if prefix.size + text.size <= columns
                    puts "#{prefix}#{text}".colorize(Core::Colour::Default::White)
                    return
                end

                if !prefix.empty? && columns - prefix.size < 24
                    puts prefix.rstrip.colorize(Core::Colour::Default::White)
                    prefix = Default::Indent
                end

                line = prefix
                indent = " " * prefix.size

                text.split.each do |word|
                    if line.size > indent.size && line.size + word.size + 1 > columns
                        puts line.colorize(Core::Colour::Default::White)
                        line = indent
                    end

                    if line.size > indent.size
                        line = "#{line} "
                    end

                    line = "#{line}#{word}"
                end

                puts line.colorize(Core::Colour::Default::White)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
