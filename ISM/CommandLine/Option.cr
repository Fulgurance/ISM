module ISM

    class CommandLine

        class Option

            module Default

                Padding = "  "
                Indent = "    "
                Usage = "Usage:"
                Example = "Example:"
                Examples = "Examples:"
                Commands = "Commands:"
                UnknownArgument = "Unknown argument %s"
                Placeholder = /\[[^\]]+\]/

            end

            getter shortText : String
            getter longText : String
            getter description : String
            getter options : Array(CommandLine::Option)
            getter subjectFirst : Bool
            getter minimumArguments : Int32
            getter multiple : Bool
            getter legacyName : String?
            getter legacyShortcut : String?

            def initialize(@shortText, @longText, @description, @options = Array(CommandLine::Option).new,
                           *, @usage : String, @examples : Array(String), @minimumArguments = 0,
                           @multiple = false, @subjectFirst = false, @legacyName = nil, @legacyShortcut = nil)
            end

            def start
                showHelp
            end

            # Match the spelling used in the menu, including short forms such as -se.
            def matches(argument : String) : Bool
                return argument == @shortText || argument == @longText
            end

            # Print the same layout for a missing value and an explicit help request.
            # Example: both "software search" and "help software search" show the search guide.
            def showHelp
                puts
                showDescription(text: @description, prefix: "", columns: Core::Notification.outputTerminalSize.first)
                showUsage
                showExamples
                showAvailableOptions
                puts
            end

            # Keep the literal command green and highlight the parts the user supplies.
            private def showUsage
                puts
                puts "#{Default::Indent}#{Default::Usage}".colorize(Core::Colour::Default::White)
                print Default::Indent
                offset = 0

                @usage.scan(Default::Placeholder) do |match|
                    print @usage[offset...match.begin(0)].colorize(Core::Colour::Default::Green)
                    print match[0].colorize(Core::Colour::Default::Purple)
                    offset = match.end(0)
                end

                puts @usage[offset..].colorize(Core::Colour::Default::Green)
            end

            # Use a singular heading when there is only one example.
            private def showExamples
                heading = @examples.size == 1 ? Default::Example : Default::Examples
                puts
                puts "#{Default::Indent}#{heading}".colorize(Core::Colour::Default::White)

                @examples.each do |example|
                    puts "#{Default::Indent}#{example}".colorize(Core::Colour::Default::Green)
                end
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
            end

        end

    end

end
