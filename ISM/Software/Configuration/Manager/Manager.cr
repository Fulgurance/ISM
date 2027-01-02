class ISM::Software::Configuration

    class Manager

        include ISM::Core::Notification::CatalogueDisplay
        alias Paint = ISM::Core::Colour::Default
        alias View = ISM::Core::Display
        alias Notice = ISM::Core::Notification

        @software : ISM::Software::Information
        @config : Configuration
        @store : Store

        def self.execute(action : Symbol)
            if action == :search && ARGV.size == 3
                searchAll(query: ARGV.last.downcase)
            else
                new(ARGV[1]).run(action: action, args: ARGV[3..])
            end
        rescue error
            conflict = ISM::Core::Interface.conflictReport(error.message.to_s)

            if conflict.empty?
                Notice.error(ISM::Core::Interface.summary(error.message.to_s, error.class.name), nil, title: Text::Failure)
            else
                STDERR.puts conflict
            end
            Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
        end

        private def self.searchAll(query : String)
            found = false

            if query.blank?
                raise ArgumentError.new(Text::NoMatch)
            end

            Ism.completedInstalledSoftwares.each do |software|
                path = Lifecycle.descriptor(software)

                if !software.passEnabled && File.file?(path)
                    config = Configuration.fromData(Lifecycle.safeRead(path), path)
                    owner = software.fullVersionName.downcase.includes?(query)

                    matches = config.files.any? do |file|
                        file.path.downcase.includes?(query) || file.description.downcase.includes?(query) ||
                            file.entries.any? { |item| item.keyword.downcase.includes?(query) || item.description.downcase.includes?(query) }
                    end

                    if owner || matches
                        new(request: software.fullVersionName).show(search: query)
                        found = true
                    end
                end
            end

            if !found
                raise ArgumentError.new(Text::NoMatch)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.owner(request : String)
            name = request.downcase

            matches = Ism.completedInstalledSoftwares.select do |item|
                !item.passEnabled && {item.name, item.fullName, item.versionName, item.fullVersionName}.any? { |candidate| candidate.downcase == name }
            end

            if matches.empty?
                raise ArgumentError.new(Text::Unknown)
            end
            unless matches.size == 1
                raise ArgumentError.new(Text::Ambiguous)
            end
            matches.first
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def initialize(request : String)
            @software = Manager.owner(request: request)
            path = Lifecycle.descriptor(@software)

            unless File.file?(path)
                raise ArgumentError.new(Configuration::Default::Missing)
            end

            @config = ISM::Error.guard { Configuration.fromData(Lifecycle.safeRead(path), path) }

            @store = ISM::Error.guard { Store.new(@software) }
        end

        private def visible(entry, value)
            entry.secret? ? Configuration::Default::Hidden : printable(value)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def limits(entry)
            low = entry.minimum || (
                if entry.kind == "port"
                    "1"
                end
            )
            high = entry.maximum || (
                if entry.kind == "port"
                    "65535"
                end
            )

            if low && high
                return "#{low} to #{high}"
            end
            if low
                return "At least #{low}"
            end
            if high
                return "At most #{high}"
            end
            nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def fileHeading(label, file)
            puts
            puts "  #{printable(label).colorize(Paint::Green)}    #{printable(file.path).colorize(Paint::Purple)}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def configurationLine(text : String, colour : ISM::Core::Colour::Value)
            space = Math.max(1, ISM::Core::Interface.width - 4)

            lines = ISM::Core::Interface.lines(text: text, space: space)

            if text.includes?("  ")
                lines = [text]
            end

            lines.each do |line|
                View.wrap(text: line, width: space).each do |part|
                    puts "    #{part.colorize(colour)}"
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def detail(label : String, value : String, colour : ISM::Core::Colour::Value)
            ISM::Core::Interface.field(label: "  " + label, value: View.safe(text: value), colour: colour, span: 18)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def currentColour(entry, values, valid)
            unless valid
                return Paint::Red
            end

            if values.empty? || entry.secret?
                return Paint::DarkGray
            end

            if values.size == 1
                case entry.kind
                when "boolean", "flag"
                    if values.first == entry.values.last?
                        return Paint::Red
                    end
                when "enumeration"
                    if Configuration::Default::DisabledChoices.includes?(values.first.downcase)
                        return Paint::Red
                    end
                end
            end

            Paint::Green
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def show(search : String? = nil, header = true)
            if header
                puts
                title(@software)
            end

            found = false

            @config.files.each do |file|
                entries = file.entries.select do |entry|
                    !search || @software.fullVersionName.downcase.includes?(search.downcase) || file.path.downcase.includes?(search.downcase) ||
                        file.description.downcase.includes?(search.downcase) || entry.keyword.downcase.includes?(search.downcase) || entry.description.downcase.includes?(search.downcase)
                end

                if entries.empty?
                    next
                end

                found = true

                heading = printable(value: file.description)
                path = printable(value: file.path)

                puts

                if ISM::Core::Interface.size(text: heading + "   " + path) + 4 <= ISM::Core::Interface.width
                    puts "    #{heading.colorize(Paint::White)}   #{path.colorize(Paint::Purple)}"
                else
                    configurationLine(text: heading, colour: Paint::White)
                    configurationLine(text: path, colour: Paint::Purple)
                end

                if file.grammar.scoped?
                    boundary = file.grammar.scopes.size == 1 ? file.grammar.scopes.first : nil
                    note = boundary ? Text::Boundary % boundary.capitalize : Text::Global

                    puts
                    ISM::Core::Interface.field(label: ISM::Core::Interface::Default::Scope, value: note, prose: true)
                end

                change = begin
                    @store.document(file)
                rescue error
                    conflict = ISM::Core::Interface.conflictReport(error.message.to_s)

                    unless conflict.empty?
                        raise error
                    end
                    nil
                end

                doc = change.try(&.parser)

                if change && !change.original && !@store.changes.has_key?(file.path)
                    puts "    #{(file.creatable ? Text::CanCreate : Text::EmptyFile).colorize(Paint::DarkGray)}"
                end
                unless doc
                    puts "    #{Text::Unavailable.colorize(Paint::Red)}"
                end
                entries.group_by(&.section).each do |section, group|
                    unless section.empty?
                        puts "\n    #{section.colorize(Paint::Green)}"
                    end

                    widths = View.widths(28, 15, 18)

                    unless search
                        puts
                        View.row(widths: widths, values: {"  Keyword", "Current", "Type"}, colours: {Paint::White, Paint::White, Paint::White})
                        puts
                    end
                    group.each do |entry|
                        values = doc.try(&.occurrences(entry).map(&.value)) || [] of String

                        if doc && entry.kind == "flag" && values.empty?
                            values << "false"
                        end

                        valid = values.all? { |v| entry.valid?(v) }

                        current = values.map { |v| visible(entry, v) }.join(" | ").presence || (doc ? Text::Empty : Configuration::Default::Absent)

                        if values == [""] && !entry.secret?
                            current = %("")
                        end

                        colour = currentColour(entry: entry, values: values, valid: valid)
                        kindColour = Paint::ConfigurationTypes.fetch(entry.kind, Paint::White)

                        if search
                            original = entry.defaultValue.try { |v| visible(entry: entry, value: v) } || Text::Undeclared

                            puts
                            configurationLine(text: printable(value: entry.keyword), colour: Paint::Lavender)
                            puts
                            ISM::Core::Interface.paragraph(text: printable(value: entry.description), indent: 6)
                            puts
                            detail(label: "Current", value: current, colour: colour)
                            detail(label: "Default", value: original, colour: Paint::White)
                            detail(label: "Type", value: entry.kind, colour: kindColour)
                            limits(entry: entry).try { |v| detail(label: "Range", value: v, colour: Paint::White) }

                            if entry.multiple
                                detail(label: "Multiple", value: "yes", colour: Paint::Green)
                            end
                            unless entry.units.empty?
                                detail(label: Text::Units, value: entry.units.join(", "), colour: Paint::Amber)
                            end
                            unless entry.values.empty? || entry.secret?
                                detail(label: "Choices", value: entry.values.join(", "), colour: Paint::Purple)
                            end

                            last = @software.configurationHistory.reverse_each.find { |edit| edit.file == file.path && edit.keyword == entry.keyword && edit.section == entry.section }

                            if last && !last.automatic && !entry.secret? && doc
                                if last.current == doc.occurrences(entry).map(&.value).inspect
                                    detail(label: Text::Origin, value: last.requester, colour: Paint::Purple)
                                    detail(label: Text::Status, value: Text::Modified, colour: Paint::Amber)
                                else
                                    detail(label: Text::Status, value: Text::External, colour: Paint::Amber)
                                end
                            elsif valid && !entry.secret? && entry.defaultValue && !values.empty? && values != [entry.defaultValue]
                                detail(label: Text::Status, value: Text::Modified, colour: Paint::Amber)
                            end
                        else
                            View.row(widths: widths, values: {"  " + entry.keyword, current, entry.kind}, colours: {Paint::White, colour, kindColour})
                        end
                        unless valid
                            puts "    #{Text::Invalid.colorize(Paint::Red)}"
                        end
                    end
                end
            end
            unless found
                raise ArgumentError.new(Text::NoMatch)
            end
            puts
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def choose(labels : Array(String), question : String)
            labels.each_with_index { |label, i| puts "    #{(i+1).to_s.colorize(Paint::Amber)}    #{label}" }
            print "  #{question} ".colorize(Paint::Yellow)
            STDOUT.flush
            index = STDIN.gets.try(&.to_i?)

            unless index && (1..labels.size).includes?(index)
                raise ArgumentError.new(Text::Cancel)
            end
            index - 1
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def ask(prompt)
            View.confirm(prompt)
            Ism.getUserAgreement
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def input(prompt, choices : Array(String), &valid : String -> Bool)
            unless STDIN.tty? && ISM::Core::Terminal.supportsAnimation
                print prompt.colorize(Paint::Amber)
                STDOUT.flush
                return STDIN.gets || raise ArgumentError.new(Text::Cancel)
            end

            value = ""

            ISM::Core::Terminal.interactive do
                loop do
                    print "\r\e[2K", prompt.colorize(Paint::Amber), value.colorize(valid.call(value) ? Paint::Green : Paint::Red)
                    STDOUT.flush
                    case key = STDIN.read_char
                    when '\u001a'
                        ISM::Core::Terminal.restore
                        Process.signal(Signal::STOP, Process.pid)
                        raise ArgumentError.new(Text::Cancel)
                    when nil, '\u0003', '\u0004', '\e' then raise ArgumentError.new(Text::Cancel)
                    when '\n', '\r' then break
                    when '\b', '\u007f' then 
                        unless value.empty?
                            value = value.rchop
                        end
                    
                    when '\t'
                        matches = choices.select { |x| x.downcase.starts_with?(value.downcase) }

                        if matches.size == 1
                            value = matches.first
                        elsif !matches.empty?
                            print "\r\n", matches.join("  ").colorize(Paint::Magenta), "\r\n"
                        end
                    else
                        if !key.control? && value.bytesize < 8192
                            value += key
                        end
                    end
                end
            end
            puts
            value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def hidden(prompt)
            ISM::Core::Terminal.secret(label: prompt.colorize(Paint::Amber).to_s, configuration: true)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def confidentialValue
            secret = hidden(Text::Value)
            confirmation = hidden(Text::Confirm)

            unless secret.matches(other: confirmation)
                raise ArgumentError.new(Text::Mismatch)
            end

            secret.access { |bytes| String.new(bytes) }
        rescue failure
            ISM::Error.propagate(failure)
        ensure
            confirmation.try(&.close)
            secret.try(&.close)
        end

        private def readValue(entry, supplied)
            if entry.secret?
                if supplied
                    raise ArgumentError.new(Text::Secret)
                end

                return confidentialValue
            end
            if supplied
                return supplied
            end
            if {"boolean", "enumeration", "flag"}.includes?(entry.kind)
                puts
                return entry.values[choose(entry.values, Text::Choice)]
            end
            input(Text::Value, entry.values) { |v| entry.valid?(v) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def modify(keyword, supplied, reset)
            matches = @config.files.flat_map do |file|
                file.entries.select { |e| e.keyword.downcase == keyword.downcase }.map { |e| {file, e} }
            end

            if matches.empty?
                raise ArgumentError.new(Text::NoMatch)
            end

            index = 0

            if matches.size > 1
                puts "\n  #{Text::Matches}\n"
                labels = matches.map { |f, e| "#{f.description}  #{printable(f.path).colorize(Paint::Purple)}  #{e.section}" }

                index = choose(labels, Text::Select)
            end

            file, entry = matches[index]

            if file.grammar.scoped? && (supplied || reset)
                puts "  #{Text::Global}  #{file.path.colorize(Paint::Purple)}"
            end

            change = @store.document(file)
            items = change.parser.occurrences(entry)
            i = 0

            if entry.multiple && !items.empty? && (!reset || items.size > 1)
                puts
                choices = items.map { |item| visible(entry, item.value) }

                unless reset
                    choices << Text::Additional
                end

                i = choose(choices, Text::Occurrence)
            end

            value = reset ? nil : readValue(entry, supplied)

            previous = items[i]?.try { |item| visible(entry, item.value) } || Text::Empty

            if value && !entry.valid?(value)
                fileHeading(file.description, file)
                puts
                View.field("Keyword", entry.keyword, Paint::Green)
                View.field("Entered value", visible(entry, value), Paint::Red)
                range = limits(entry)

                if range
                    View.field("Allowed range", range, Paint::Purple)
                end
                unless entry.values.empty? || entry.secret?
                    View.field("Choices", entry.values.join(", "), Paint::Purple)
                end
                puts
                outside = range && value.to_i64? && {"integer", "port"}.includes?(entry.kind)
                puts Notice.errorHeading(outside ? "Value outside the allowed range" : Text::Invalid, installation: true)
                puts
                if items[i]?
                    View.field("Current", previous, Paint::Amber)
                end
                puts "  No file was changed."
                Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
            end
            @store.queue(change, entry, value, i)
            label = entry.keyword.colorize(Paint::Green)
            nextValue = value ? visible(entry, value) : "reset"

            message = value ? Text::Set % {label, nextValue.colorize(Paint::Amber)} : Text::Reset % label

            summary = "#{printable(file.path).colorize(Paint::Purple)}  #{printable(entry.section)}  #{label}:  #{previous.colorize(Paint::DarkGray)} -> #{nextValue.colorize(Paint::Green)}"
            {message, summary}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def run(action : Symbol, args : Array(String))
            case action
            when :show then show
            when :search then show(args[0])
            when :edit
                title(@software)
                keywords = @config.files.flat_map(&.entries.map(&.keyword)).uniq.sort
                summary = Array(String).new

                loop do
                    word = input(Text::Keyword, keywords) { |v| keywords.any? { |k| k.downcase == v.downcase } }
                    show(word, header: false)
                    summary << modify(word, nil, false)[1]
                    unless ask(Text::Again)
                        break
                    end
                end
                View.heading(Text::Pending)
                summary.each { |row| puts "    #{row}" }
                unless ask(Text::Save)
                    return
                end
                @store.commit
                Notice.runningProcess(Text::Success)
            else
                message, _ = modify(args[0], args[1]?, action == :reset)
                @store.commit
                Notice.runningProcess(message)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
