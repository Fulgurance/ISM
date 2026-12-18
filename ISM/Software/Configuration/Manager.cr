class ISM::Software::Configuration
    class Manager
        include ISM::Core::Notification::CatalogueDisplay
        alias Paint = ISM::Core::Colour::Default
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
            Pending = "Pending configuration changes"
            Success = "Configuration successfully updated"
            Set = "Successfully set %s to %s"
            Reset = "Successfully reset %s"
            Fields = "Keyword"
            Current = "Current value"
            Original = "Default value"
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
            Allowed = "Accepted values"
            Global = "Global settings only"
            Minimum = "Minimum"
            Maximum = "Maximum"
            Type = "Type"
            Description = "Description"
            FilePath = "File"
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

        private def field(label, value, colour)
            puts "    #{"#{label}:".ljust(20)}#{printable(value).colorize(colour)}"
        end

        def show(search : String? = nil)
            puts
            title(@software)
            found = false
            @config.files.each do |file|
                entries = file.entries.select do |entry|
                    !search || entry.keyword.downcase.includes?(search.downcase) || entry.description.downcase.includes?(search.downcase)
                end
                next if entries.empty?
                found = true
                puts "\n  #{file.description.colorize(Paint::Green)}"
                puts "  #{file.path.colorize(Paint::Magenta)}"
                if file.grammar.scoped?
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
                    width = Math.min(36, Math.max(22, group.max_of(&.keyword.size) + 2))
                    puts "\n    #{Text::Fields.ljust(width)}#{Text::Current.ljust(22)}#{Text::Original}" unless search
                    group.each do |entry|
                        values = doc.try(&.occurrences(entry).map(&.value)) || [] of String
                        values << "false" if doc && entry.kind == "flag" && values.empty?
                        valid = values.all? { |v| entry.valid?(v) }
                        current = values.map { |v| visible(entry, v) }.join(" | ").presence || (doc ? Text::Empty : Configuration::Default::Absent)
                        current = %("") if values == [""]
                        colour = !valid ? Paint::Red : (values.empty? ? Paint::DarkGray : Paint::Amber)
                        original = entry.defaultValue || Text::Undeclared
                        if search
                            puts "\n  #{entry.keyword.colorize(Paint::Magenta)}\n"
                            field(Text::Description, entry.description, Paint::Green)
                            field(Text::Type, entry.kind, Paint::Magenta)
                            entry.minimum.try { |v| field(Text::Minimum, v, Paint::Amber) }
                            entry.maximum.try { |v| field(Text::Maximum, v, Paint::Amber) }
                            field(Text::Units, entry.units.join(" | "), Paint::Amber) unless entry.units.empty?
                            unless entry.values.empty?
                                puts "    #{"#{Text::Allowed}:".ljust(20)}#{entry.values.map { |v| v.colorize(Paint::Amber) }.join(" | ")}"
                            end
                            field(Text::Original, original, Paint::DarkGray)
                            field(Text::Current, current, colour)
                            field(Text::Status, Text::Modified, Paint::Amber) if valid && entry.defaultValue && !values.empty? && values != [original]
                        else
                            puts "    #{entry.keyword.ljust(width).colorize(Paint::Magenta)}#{current.ljust(22).colorize(colour)} #{original.colorize(Paint::DarkGray)}"
                        end
                        puts "    #{Text::Invalid.colorize(Paint::Red)}" unless valid
                    end
                end
            end
            raise ArgumentError.new(Text::NoMatch) unless found
            puts
        end

        private def choose(labels : Array(String), question : String)
            labels.each_with_index { |label, i| puts "    [#{(i+1).to_s.colorize(Paint::Green)}] #{label}" }
            Notice.printQuestion(question, (1..labels.size).to_a.join("/"))
            index = STDIN.gets.try(&.to_i?)
            raise ArgumentError.new(Text::Cancel) unless index && (1..labels.size).includes?(index)
            index - 1
        end

        private def ask(prompt)
            Notice.printQuestion(prompt)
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
                labels = matches.map { |f, e| "#{f.description}  #{f.path.colorize(Paint::Magenta)}  #{e.section}" }
                index = choose(labels, Text::Select)
            end
            file, entry = matches[index]
            if file.grammar.scoped?
                puts "#{Text::Global}  #{file.path.colorize(Paint::Magenta)}"
            end
            change = @store.document(file)
            items = change.parser.occurrences(entry)
            i = 0
            if entry.multiple && !items.empty? && (!reset || items.size > 1)
                choices = items.map { |item| visible(entry, item.value) }
                choices << Text::Additional unless reset
                i = choose(choices, Text::Occurrence)
            end
            value = reset ? nil : readValue(entry, supplied)
            @store.queue(change, entry, value, i)
            label = entry.keyword.colorize(Paint::Magenta)
            message = value ? Text::Set % {label, visible(entry, value).colorize(Paint::Amber)} : Text::Reset % label
            {message, "#{file.path}  #{entry.section}  #{label}  #{value ? visible(entry, value) : "reset"}"}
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
                    show(word)
                    summary << modify(word, nil, false)[1]
                    break unless ask(Text::Again)
                end
                puts "\n#{Text::Pending.colorize(Paint::Green)}"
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
