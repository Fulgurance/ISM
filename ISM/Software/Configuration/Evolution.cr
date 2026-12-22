class ISM::Software::Configuration
    module Evolution
        alias View = ISM::Core::Display
        alias Paint = ISM::Core::Colour::Default

        module Default
            Introduced = "Introduced"
            Removed = "Removed"
            Renamed = "Renamed"
            Changed = "Default changed"
            Type = "Type changed"
            Constraints = "Constraints changed"
            Description = "Description changed"
            Deprecated = "Deprecated"
            Restored = "Deprecation withdrawn"
            FileChanged = "File changed"
            FileAdded = "File added"
            FileRemoved = "File removed"
            Summary = "Configuration changes"
            Instruction = "    Run ism software showconfigurationhistory"
        end

        # The installation task owns this tally. Only successful tasks print it.
        @@counts = Hash(String, Int32).new(0)

        private def self.record(software, path, operation, entry = nil, previous = nil, current = nil, beforeDigest = nil, afterDigest = nil)
            event = Information::ConfigurationChange.new
            event.file = path
            event.keyword = entry.try(&.keyword) || String.new
            event.section = entry.try(&.section) || String.new
            event.operation = operation
            event.previous = previous || String.new
            event.current = current || String.new
            event.beforeDigest = beforeDigest || String.new
            event.afterDigest = afterDigest || String.new
            event.time = Time.utc.to_rfc3339
            event.version = software.version.to_s
            software.configurationChanges << event
            @@counts[operation] += 1
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.constraints(entry)
            {entry.minimum, entry.maximum, entry.values, entry.units, entry.multiple,
             entry.separator, entry.operator, entry.padding}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def self.distributed(software, path, entry)
            if entry.secret?
                return Configuration::Default::Hidden
            end

            row = software.configurationDefaults.find do |item|
                item.file == path && item.keyword == entry.keyword && item.section == entry.section
            end
            row.try(&.value) || entry.defaultValue || Configuration::Default::Absent
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.compare(software, previous, before, after)
            unless previous
                return
            end

            oldFiles = before.try(&.files) || [] of ConfigFile
            newFiles = after.try(&.files) || [] of ConfigFile

            (oldFiles + newFiles).map(&.path).uniq.each do |path|
                old = oldFiles.find { |file| file.path == path }.try(&.entries) || [] of Entry
                fresh = newFiles.find { |file| file.path == path }.try(&.entries) || [] of Entry
                remaining = old.to_h { |item| { {item.section, item.keyword}, item } }
                renamed = Set(Tuple(String, String)).new

                fresh.each do |entry|
                    prior = remaining.delete({entry.section, entry.keyword})

                    if name = entry.renamedFrom
                        key = {entry.section, name}

                        if fresh.any? { |item| item.section == entry.section && item.keyword == name } || !renamed.add?(key)
                            Configuration.invalid
                        end

                        if source = remaining.delete(key)
                            if prior
                                Configuration.invalid
                            end

                            record(software: software, path: path, operation: Default::Renamed, entry: entry, previous: name, current: entry.keyword)
                            prior = source
                        end
                    end

                    value = distributed(software: software, path: path, entry: entry)

                    if prior
                        original = distributed(software: previous, path: path, entry: prior)

                        if original != value && !prior.secret? && !entry.secret?
                            record(software: software, path: path, operation: Default::Changed, entry: entry, previous: original, current: value)
                        end

                        if prior.kind != entry.kind
                            record(software: software, path: path, operation: Default::Type, entry: entry, previous: prior.kind, current: entry.kind)
                        end

                        if constraints(entry: prior) != constraints(entry: entry)
                            record(software: software, path: path, operation: Default::Constraints, entry: entry)
                        end

                        if prior.description != entry.description
                            record(software: software, path: path, operation: Default::Description, entry: entry)
                        end
                    else
                        record(software: software, path: path, operation: Default::Introduced, entry: entry, current: value)
                    end

                    if entry.deprecated != (prior.try(&.deprecated) || false)
                        operation = entry.deprecated ? Default::Deprecated : Default::Restored
                        record(software: software, path: path, operation: operation, entry: entry)
                    end
                end

                remaining.each_value do |entry|
                    record(software: software, path: path, operation: Default::Removed, entry: entry)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Never read or persist text from opaque configuration files.
        def self.files(software, previous, records, descriptors)
            known = descriptors.map(&.path).to_set
            declared = Lifecycle.declared(software: software) | Lifecycle.declared(software: previous)
            old = previous.installedFiles.select(&.distributedChecksum).to_h { |item| {item.path, item.distributedChecksum} }
            fresh = records.select(&.distributedChecksum).to_h { |item| {item.path, item.distributedChecksum} }

            (old.keys + fresh.keys).uniq.each do |path|
                if known.includes?(path) || !(declared.includes?(path) || path.starts_with?(Lifecycle::Default::ConfigRoot))
                    next
                end

                left = old[path]?
                right = fresh[path]?

                if left == right
                    next
                end

                operation = Default::FileChanged

                unless old.has_key?(path)
                    operation = Default::FileAdded
                end

                unless fresh.has_key?(path)
                    operation = Default::FileRemoved
                end

                record(software: software, path: path, operation: operation, beforeDigest: left, afterDigest: right)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.summary
            if @@counts.empty?
                return
            end

            View.heading(text: Default::Summary)

            @@counts.each do |operation, count|
                colour = Paint::Amber

                if {Default::Introduced, Default::FileAdded}.includes?(operation)
                    colour = Paint::Green
                elsif {Default::Removed, Default::FileRemoved}.includes?(operation)
                    colour = Paint::Red
                end

                View.field(label: operation, value: count.to_s, colour: colour)
            end
            puts
            puts Default::Instruction.colorize(Paint::Green)
            @@counts.clear
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
