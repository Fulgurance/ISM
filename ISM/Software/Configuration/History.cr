class ISM::Software::Configuration
    module History
        alias Text = Manager::Text
        alias Event = Evolution::Default
        alias View = Core::Display
        alias Paint = Core::Colour::Default
        alias Notice = Core::Notification

        module Default
            All = "all"
            Empty = "No configuration changes awaiting review"
            NoHistory = "No recorded configuration changes"
            Review = "Review configuration"
            Question = "Mark the displayed changes as reviewed?"
            Choices = "y/N"
            Unchanged = "Reviewed    Configuration unchanged"
            Pending = "Pending"
            Reviewed = "Reviewed"
            Choice = "Administrator preference preserved"
            Awaiting = "Awaiting review"
            Path = "File"
            Section = "Section"
            Keyword = "Setting"
            Version = "Version"
            Operation = "Change"
            Date = "Recorded"
            Before = "Previous"
            After = "New"
            AllHint = "    Run ism software %s showconfigurationhistory all"
            HistoryHint = "    Run ism software showconfigurationhistory all"
            Widths = {23, 20, 16, 10}
            Arrow = " → "
            ChangedHint = "Review does not change this setting or its update policy"
        end

        def self.execute(request : String?, filter : String?, review = false)
            if request
                owner = Manager.owner(request: request)

                if review
                    acknowledge(software: owner, keyword: filter.not_nil!)
                    return
                end

                owners = [owner]
            else
                owners = Ism.completedInstalledSoftwares.reject(&.passEnabled)
            end

            all = filter.try(&.downcase) == Default::All
            keyword = all ? nil : filter
            pending = filter.nil?
            found = false
            View.heading(text: Text::History)

            if pending
                count = owners.sum { |software| software.configurationChanges.count(&.reviewedAt.empty?) }
                View.field(label: Default::Awaiting, value: count.to_s, colour: Paint::Amber)
            end

            owners.each do |software|
                changes = software.configurationChanges.select do |event|
                    (!pending || event.reviewedAt.empty?) && (!keyword || matches(event: event, keyword: keyword))
                end
                edits = software.configurationHistory.select do |edit|
                    !pending && (!keyword || matches(event: edit, keyword: keyword))
                end

                if edits.empty? && changes.empty?
                    next
                end

                found = true
                puts
                Notice::CatalogueDisplay.title(software: software)
                unless keyword
                    overview(software: software, changes: changes, edits: edits, pending: pending)
                    next
                end

                rows = changes.map(&.as(Information::ConfigurationChange | Information::ConfigurationEdit))
                rows.concat(edits)
                rows.sort_by!(&.time)

                rows.reverse_each do |row|
                    if row.is_a?(Information::ConfigurationChange)
                        describe(software: software, event: row, detailed: !pending)
                    else
                        showEdit(edit: row)
                    end
                end
            end

            puts

            if !found
                puts(pending ? Default::Empty : Default::NoHistory)
            elsif pending
                hint = request ? Default::AllHint % View.safe(text: request) : Default::HistoryHint
                puts hint.colorize(Paint::Green)
            end
        rescue error
            Notice.error(message: Core::Interface.summary(reason: error.message.to_s, fallback: error.class.name), error: nil, title: Text::Failure)
            Ism.exitProgram(code: Core::ExitCode::InvalidSetting)
        end

        private def self.matches(event, keyword)
            if event.keyword.empty?
                return event.file == keyword
            end

            event.keyword.downcase == keyword.downcase || qualified(event: event) == keyword
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.qualified(event)
            [event.file, event.section, event.keyword].reject(&.empty?).join(':')
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.overview(software, changes, edits, pending)
            widths = View.widths(*Default::Widths)

            changes.reverse_each.group_by { |item| {item.file, item.version} }.each do |key, entries|
                puts
                View.field(label: key[1], value: key[0], colour: Paint::Purple)

                entries.each do |event|
                    name = [event.section, event.keyword].reject(&.empty?).join(':')
                    value = [event.previous, event.current].reject(&.empty?).join(Default::Arrow)
                    status = String.new
                    shade = Paint::Amber

                    if name.empty?
                        name = Default::Path
                    end

                    unless pending
                        status = Default::Pending

                        unless event.reviewedAt.empty?
                            status = Default::Reviewed
                            shade = Paint::Green
                        end
                    end

                    View.row(widths: widths, values: [name, event.operation, value, status],
                             colours: [Paint::White, ink(operation: event.operation), Paint::White, shade])

                    if preserved?(software: software, event: event)
                        View.field(label: Text::Origin, value: Default::Choice, colour: Paint::Lavender)
                    end
                end
            end

            edits.reverse_each { |edit| showEdit(edit: edit) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.showEdit(edit)
            puts
            View.field(label: Default::Date, value: edit.time, colour: Paint::Green)
            View.field(label: Default::Path, value: qualified(event: edit), colour: Paint::Purple)
            View.field(label: Text::Requester, value: edit.requester, colour: Paint::Green)
            View.field(label: Text::Origin, value: edit.automatic ? Text::Automatic : edit.requester, colour: Paint::Lavender)
            View.field(label: Text::Previous, value: edit.previous, colour: Paint::White)
            View.field(label: Text::Current, value: edit.current, colour: Paint::Green)
            View.field(label: Text::Transaction, value: edit.transaction, colour: Paint::Amber)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.preserved?(software, event)
            unless event.operation == Event::Changed
                return false
            end

            last = software.configurationHistory.reverse_each.find do |edit|
                edit.file == event.file && edit.section == event.section && edit.keyword == event.keyword && edit.time <= event.time
            end
            !!last && !last.automatic
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.ink(operation)
            case operation
            when Event::Introduced, Event::FileAdded
                Paint::Green
            when Event::Removed, Event::FileRemoved
                Paint::Red
            else
                Paint::Amber
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.describe(software, event, detailed)
            colour = ink(operation: event.operation)
            puts
            View.field(label: Default::Path, value: event.file, colour: Paint::Purple)

            unless event.section.empty?
                View.field(label: Default::Section, value: event.section, colour: Paint::White)
            end

            unless event.keyword.empty?
                View.field(label: Default::Keyword, value: event.keyword, colour: Paint::White)
            end

            View.field(label: Default::Operation, value: event.operation, colour: colour)
            View.field(label: Default::Version, value: event.version, colour: Paint::White)

            unless event.previous.empty?
                View.field(label: Default::Before, value: event.previous, colour: Paint::White)
            end

            unless event.current.empty?
                View.field(label: Default::After, value: event.current, colour: colour)
            end

            if detailed
                View.field(label: Default::Date, value: event.time, colour: Paint::White)

                if event.reviewedAt.empty?
                    View.field(label: Text::Status, value: Default::Pending, colour: Paint::Amber)
                else
                    View.field(label: Default::Reviewed, value: event.reviewedAt, colour: Paint::Green)
                end
            end

            if preserved?(software: software, event: event)
                View.field(label: Text::Origin, value: Default::Choice, colour: Paint::Lavender)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.acknowledge(software, keyword)
            changes = software.configurationChanges.select do |event|
                event.reviewedAt.empty? && matches(event: event, keyword: keyword)
            end

            if changes.empty?
                puts Default::Empty
                return
            end

            if changes.map { |event| {event.file, event.section, event.keyword} }.uniq.size > 1
                changes.map { |event| qualified(event: event) }.uniq.each do |name|
                    puts View.safe(text: name)
                end
                raise ArgumentError.new(Text::Matches)
            end

            digest = Digest::SHA512.new.file(software.installedFilePath).hexfinal
            View.heading(text: Default::Review)
            Notice::CatalogueDisplay.title(software: software)

            changes.each do |event|
                describe(software: software, event: event, detailed: true)
            end

            puts
            puts Default::ChangedHint
            puts
            Notice.printQuestion(question: Default::Question, choices: Default::Choices, highlight: true)
            answer = STDIN.gets.try(&.strip.downcase)
            puts

            unless answer == CommandLine::Default::YesReplyOption || answer == CommandLine::Default::YesShortReplyOption
                return
            end

            unless Digest::SHA512.new.file(software.installedFilePath).hexfinal == digest
                raise IO::Error.new(Configuration::Default::Changed)
            end

            now = Time.utc.to_rfc3339
            changes.each { |event| event.reviewedAt = now }

            begin
                Ism.saveConfigurationRecords(software: software, records: software.installedFiles)
            rescue failure
                changes.each { |event| event.reviewedAt = String.new }
                ISM::Error.propagate(failure)
            end

            puts Default::Unchanged.colorize(Paint::Green)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
