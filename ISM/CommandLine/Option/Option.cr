module ISM
    class CommandLine
        class Option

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

            # Only full command names are case insensitive.
            def matches(argument : String) : Bool
                return argument == @shortText || argument.downcase == @longText.downcase
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def showSubjectHelp(subject : String, selected : Option? = nil)
                name = Core::Display.safe(text: subject)
                actions = selected ? [selected] : @options.select(&.subjectFirst)
                width = actions.max_of(&.shortText.size) + Default::Padding.size

                Core::Display.heading(text: Default::SubjectHeading % {@longText.capitalize, name[0, Default::SubjectWidth]})

                if selected
                    Core::Interface.paragraph(text: selected.description)
                    puts
                end

                actions.each do |action|
                    action.showSubjectUsage(subject: name, width: width)
                end

                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def showSubjectUsage(subject : String, width : Int32)
                prefix, _, suffix = @usage.partition(Default::Placeholder)
                label = @shortText.colorize(Core::Colour::Default::Amber)
                command = prefix + subject + " " + @longText
                values = suffix.lchop(" " + @longText)

                Core::Interface.field(label: label.to_s, value: command.colorize(Core::Colour::Default::Green).to_s + values.colorize(Core::Colour::Default::Purple).to_s, span: width)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Print the same layout for a missing value and an explicit help request.
            # Example: both "software search" and "help software search" show the search guide.
            def showHelp
                puts
                unless @options.empty?
                    heading = Default::Menus[@longText]? || @longText.capitalize
                    Core::Interface.menu(name: heading, description: @description, options: @options, examples: @examples)
                    return
                end

                showDescription(text: @description, prefix: Default::Padding, columns: Core::Notification.outputTerminalSize.first)
                showUsage
                if @examples.any? { |entry| entry != @usage }
                    showExamples
                end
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
                    print @usage[offset...match.begin(0)].colorize(Core::Colour::Default::Green)
                    print match[0][1...-1].colorize(Core::Colour::Default::Purple)
                    offset = match.end(0)
                end
                puts @usage[offset..].colorize(Core::Colour::Default::Green)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def showExamples
                puts
                puts "  #{@examples.size == 1 ? Default::Example : Default::Examples}".colorize(Core::Colour::Default::Green)

                @examples.reject { |entry| entry == @usage }.each do |example|
                    puts "      #{example.colorize(Core::Colour::Default::Green)}"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Calculate the column widths from the visible command names only.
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
