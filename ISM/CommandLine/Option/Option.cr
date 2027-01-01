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

            def showSubjectHelp(subject : String, selected : Option? = nil, allowed : Array(String)? = nil)
                name = Core::Display.safe(text: subject)
                actions = @options.select { |entry| entry.subjectFirst && (!allowed || allowed.includes?(entry.longText)) }

                width = actions.max_of(&.shortText.size) + Default::Padding.size

                Core::Display.heading(text: Default::SubjectHeading % {@longText.capitalize, name[0, Default::SubjectWidth]})

                if selected && actions.includes?(selected)
                    selected.showHelp
                    return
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
                name = subject.colorize(Core::Colour::Default::Purple)
                command = prefix.colorize(Core::Colour::Default::White)
                action = (" " + @longText).colorize(Core::Colour::Default::Green)
                values = suffix.lchop(" " + @longText).colorize(Core::Colour::Default::White)

                Core::Interface.field(label: label.to_s, value: "#{command}#{name}#{action}#{values}", span: width)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Print the same layout for a missing value and an explicit help request.
            # Example: both "software search" and "help software search" show the search guide.
            def showHelp
                unless @options.empty?
                    heading = Default::Menus[@longText]? || @longText.capitalize
                    Core::Interface.menu(name: heading, description: @description, options: @options, examples: @examples, policy: is_a?(ISM::Option::Security::Scope))
                    return
                end

                puts
                Core::Interface.paragraph(text: @description, indent: Default::Padding.size)
                Core::Interface.title(label: Default::Usage)
                command(text: @usage, usage: true)
                Core::Interface.title(label: Default::Shortcut)
                puts "      #{@shortText.colorize(Core::Colour::Default::Amber)}"

                examples = @examples.reject { |entry| entry == @usage || entry.includes?('[') || entry.includes?("<value>") }

                unless examples.empty?
                    Core::Interface.title(label: examples.size == 1 ? Default::Example : Default::Examples)

                    examples.each do |example|
                        command(text: example, usage: false)
                    end
                end

                puts
            rescue failure
                ISM::Error.propagate(failure)
            end

            # Match command words in order, including actions following a subject.
            private def command(*, text : String, usage : Bool)
                actions = @usage.split(/[\[<]/).first.split
                indent = Default::Indent + Default::Padding
                line = indent

                text.scan(Default::Tokens) do |match|
                    word = match[0]
                    colour = Core::Colour::Default::Argument

                    if actions.first?.try(&.compare(word, case_insensitive: true)) == 0
                        actions.shift
                        colour = Core::Colour::Default::Green
                    elsif word.compare(@longText, case_insensitive: true) == 0
                        colour = Core::Colour::Default::Green
                    elsif usage
                        colour = Core::Colour::Default::Purple
                    end

                    if line != indent && Core::Interface.size(text: line) + Core::Interface.size(text: word) + 1 > Core::Interface.width
                        puts line

                        indent = Default::Indent * 2
                        line = indent
                    end

                    if line != indent
                        line += " "
                    end

                    if name = Default::ExampleName.match(word)
                        line += Core::Interface.identity(port: name[1], name: name[2])
                    else
                        line += word.colorize(colour).to_s
                    end
                end

                puts line
            rescue failure
                ISM::Error.propagate(failure)
            end
        end
    end
end
