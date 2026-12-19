class ISM::Software::Configuration
    class Manager
        include ISM::Core::Notification::CatalogueDisplay
        alias Paint = ISM::Core::Colour::Default
        alias View = ISM::Core::Display
        alias Notice = ISM::Core::Notification

        module Text
            Unknown = "No installed software matches this request."
            Ambiguous = "Specify the installed software version or port."
            NoMatch = "No matching configuration entry."
            Select = "Which configuration would you like to modify?"
            Occurrence = "Which occurrence would you like to modify?"
            Additional = "Add another occurrence"
            Choice = "Select a value:"
            Cancel = "Configuration changes cancelled."
            Keyword = "Configuration keyword: "
            Value = "New value: "
            Confirm = "Confirm the new value: "
            Secret = "Enter secrets interactively without a command-line value."
            Mismatch = "The two values do not match."
            Again = "Modify another entry?"
            Save = "Save these changes?"
            Pending = "Pending changes"
            Success = "Configuration successfully updated"
            Set = "Successfully set %s to %s"
            Reset = "Successfully reset %s"
            Invalid = "Invalid value"
            Unavailable = "Cannot safely interpret this configuration."
            EmptyFile = "File absent"
            CanCreate = "File absent. ISM can create it when you set a value."
            Undeclared = "Not specified"
            Status = "Status"
            Modified = "Modified"
            Empty = "No explicit value"
            Matches = "Multiple configuration entries match your request"
            Failure = "Configuration operation failed"
            Global = "Global settings only"
            Units = "Units"
        end

        @software : ISM::Software::Information
        @config : Configuration
        @store : Store

        def self.execute(action : Symbol)
            new(ARGV[1]).run(action, ARGV[3..])
        rescue error
            Notice.runningProcess(Text::Failure, failed: true)
            puts "Reason: #{error.message.to_s.inspect[1...-1].colorize(Paint::Red)}"
            Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
        end

        def initialize(request : String)
            name = request.downcase
            matches = Ism.completedInstalledSoftwares.select do |item|
                !item.passEnabled && {item.name, item.fullName, item.versionName, item.fullVersionName}.any? { |candidate| candidate.downcase == name }
            end
            raise ArgumentError.new(Text::Unknown) if matches.empty?
            raise ArgumentError.new(Text::Ambiguous) unless matches.size == 1
            @software = matches.first
            path = Lifecycle.descriptor(@software)
            raise ArgumentError.new(Configuration::Default::Missing) unless File.file?(path)
            @config = Configuration.fromData(Lifecycle.safeRead(path), path)
            @store = Store.new(@software)
        end

        private def visible(entry, value)
            entry.secret? ? Configuration::Default::Hidden : printable(value)
        end

        private def limits(entry)
            low = entry.minimum || ("1" if entry.kind == "port")
            high = entry.maximum || ("65535" if entry.kind == "port")
            return "#{low} to #{high}" if low && high
            return "At least #{low}" if low
            return "At most #{high}" if high
            nil
        end

        private def fileHeading(label, file)
            puts
            puts "  #{printable(label).colorize(Paint::Green)}    #{printable(file.path).colorize(Paint::Lavender)}"
        end

        def show(search : String? = nil, header = true)
            if header
                puts
                title(@software)
            end
            found = false
            @config.files.each do |file|
                entries = file.entries.select do |entry|
                    !search || entry.keyword.downcase.includes?(search.downcase) || entry.description.downcase.includes?(search.downcase)
                end
                next if entries.empty?
                found = true
                fileHeading(file.description, file) unless search
                if file.grammar.scoped? && !search
                    puts "    #{Text::Global.colorize(Paint::DarkGray)}"
                end
                change = @store.document(file) rescue nil
                doc = change.try(&.parser)
                if change && !change.original && !@store.changes.has_key?(file.path)
                    puts "    #{(file.creatable ? Text::CanCreate : Text::EmptyFile).colorize(Paint::DarkGray)}"
                end
                puts "    #{Text::Unavailable.colorize(Paint::Red)}" unless doc
                entries.group_by(&.section).each do |section, group|
                    puts "\n    #{section.colorize(Paint::Green)}" unless section.empty?
                    widths = View.widths(Math.max(26, group.max_of(&.keyword.size)), 21, 18)
                    unless search
                        puts
                        View.row(widths, {"Keyword", "Current", "Type"}, {Paint::White, Paint::White, Paint::White})
                        puts
                    end
                    group.each do |entry|
                        values = doc.try(&.occurrences(entry).map(&.value)) || [] of String
                        values << "false" if doc && entry.kind == "flag" && values.empty?
                        valid = values.all? { |v| entry.valid?(v) }
                        current = values.map { |v| visible(entry, v) }.join(" | ").presence || (doc ? Text::Empty : Configuration::Default::Absent)
                        current = %("") if values == [""] && !entry.secret?
                        colour = !valid ? Paint::Red : (values.empty? ? Paint::DarkGray : Paint::Amber)
                        original = entry.defaultValue.try { |v| visible(entry, v) } || Text::Undeclared
                        if search
                            fileHeading(entry.keyword, file)
                            puts "    #{Text::Global.colorize(Paint::DarkGray)}" if file.grammar.scoped?
                            puts
                            puts "  #{printable(entry.description)}"
                            View.field("Current", current, colour)
                            View.field("Default", original, Paint::Amber)
                            View.field("Type", entry.kind, Paint::Purple)
                            limits(entry).try { |v| View.field("Range", v, Paint::Purple) }
                            View.field("Multiple", "yes", Paint::Green) if entry.multiple
                            View.field(Text::Units, entry.units.join(", "), Paint::Amber) unless entry.units.empty?
                            View.field("Choices", entry.values.join(", "), Paint::Purple) unless entry.values.empty? || entry.secret?
                            View.field(Text::Status, Text::Modified, Paint::Amber) if valid && !entry.secret? && entry.defaultValue && !values.empty? && values != [entry.defaultValue]
                        else
                            View.row(widths, {entry.keyword, current, entry.kind}, {Paint::Green, colour, Paint::Purple})
                        end
                        puts "    #{Text::Invalid.colorize(Paint::Red)}" unless valid
                    end
                end
            end
            raise ArgumentError.new(Text::NoMatch) unless found
            puts
        end

        private def choose(labels : Array(String), question : String)
            labels.each_with_index { |label, i| puts "    #{(i+1).to_s.colorize(Paint::Amber)}    #{label}" }
            print "  #{question} ".colorize(Paint::Yellow)
            STDOUT.flush
            index = STDIN.gets.try(&.to_i?)
            raise ArgumentError.new(Text::Cancel) unless index && (1..labels.size).includes?(index)
            index - 1
        end

        private def ask(prompt)
            View.confirm(prompt)
            Ism.getUserAgreement
        end

        private def input(prompt, choices : Array(String), &valid : String -> Bool)
            unless STDIN.tty? && ISM::Core::Terminal.supportsAnimation
                print prompt.colorize(Paint::Amber)
                STDOUT.flush
                return STDIN.gets || raise ArgumentError.new(Text::Cancel)
            end
            value = ""
            STDIN.raw do
                loop do
                    print "\r\e[2K", prompt.colorize(Paint::Amber), value.colorize(valid.call(value) ? Paint::Green : Paint::Red)
                    STDOUT.flush
                    case key = STDIN.read_char
                    when nil, '\u0003', '\u0004', '\e' then raise ArgumentError.new(Text::Cancel)
                    when '\n', '\r' then break
                    when '\b', '\u007f' then value = value.rchop unless value.empty?
                    when '\t'
                        matches = choices.select { |x| x.downcase.starts_with?(value.downcase) }
                        if matches.size == 1
                            value = matches.first
                        elsif !matches.empty?
                            print "\r\n", matches.join("  ").colorize(Paint::Magenta), "\r\n"
                        end
                    else
                        value += key if !key.control? && value.bytesize < 8192
                    end
                end
            end
            puts
            value
        end

        private def hidden(prompt)
            raise ArgumentError.new(Text::Secret) unless STDIN.tty?
            print prompt.colorize(Paint::Amber)
            STDOUT.flush
            STDIN.noecho { STDIN.gets } || raise ArgumentError.new(Text::Cancel)
        ensure
            puts
        end

        private def readValue(entry, supplied)
            if entry.secret?
                raise ArgumentError.new(Text::Secret) if supplied
                secret = hidden(Text::Value)
                raise ArgumentError.new(Text::Mismatch) if secret != hidden(Text::Confirm)
                return secret
            end
            return supplied if supplied
            if {"boolean", "enumeration", "flag"}.includes?(entry.kind)
                puts
                return entry.values[choose(entry.values, Text::Choice)]
            end
            input(Text::Value, entry.values) { |v| entry.valid?(v) }
        end

        private def modify(keyword, supplied, reset)
            matches = @config.files.flat_map do |file|
                file.entries.select { |e| e.keyword.downcase == keyword.downcase }.map { |e| {file, e} }
            end
            raise ArgumentError.new(Text::NoMatch) if matches.empty?
            index = 0
            if matches.size > 1
                puts "\n  #{Text::Matches}\n"
                labels = matches.map { |f, e| "#{f.description}  #{printable(f.path).colorize(Paint::Lavender)}  #{e.section}" }
                index = choose(labels, Text::Select)
            end
            file, entry = matches[index]
            if file.grammar.scoped? && (supplied || reset)
                puts "  #{Text::Global}  #{file.path.colorize(Paint::Lavender)}"
            end
            change = @store.document(file)
            items = change.parser.occurrences(entry)
            i = 0
            if entry.multiple && !items.empty? && (!reset || items.size > 1)
                puts
                choices = items.map { |item| visible(entry, item.value) }
                choices << Text::Additional unless reset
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
                View.field("Allowed range", range, Paint::Purple) if range
                View.field("Choices", entry.values.join(", "), Paint::Purple) unless entry.values.empty? || entry.secret?
                puts
                outside = range && value.to_i64? && {"integer", "port"}.includes?(entry.kind)
                puts Notice.errorHeading(outside ? "Value outside the allowed range" : Text::Invalid, installation: true)
                puts
                View.field("Current", previous, Paint::Amber) if items[i]?
                puts "  No file was changed."
                Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
            end
            @store.queue(change, entry, value, i)
            label = entry.keyword.colorize(Paint::Green)
            nextValue = value ? visible(entry, value) : "reset"
            message = value ? Text::Set % {label, nextValue.colorize(Paint::Amber)} : Text::Reset % label
            summary = "#{printable(file.path).colorize(Paint::Lavender)}  #{printable(entry.section)}  #{label}:  #{previous.colorize(Paint::DarkGray)} -> #{nextValue.colorize(Paint::Green)}"
            {message, summary}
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
                    break unless ask(Text::Again)
                end
                View.heading(Text::Pending)
                summary.each { |row| puts "    #{row}" }
                return unless ask(Text::Save)
                @store.commit
                Notice.runningProcess(Text::Success)
            else
                message, _ = modify(args[0], args[1]?, action == :reset)
                @store.commit
                Notice.runningProcess(message)
            end
        end
    end
end
