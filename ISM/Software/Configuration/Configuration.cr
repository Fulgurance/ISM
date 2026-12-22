module ISM
    class Software
        class Configuration
            include Core::Data::Exportable

            module Default
                Filename = "Configuration.inf"
                Map = "ConfigurationSecurityMap.inf"
                Invalid = "Invalid configuration descriptor"
                Shadow = "A global %s could override a conditional value. Edit the file directly."
                Unsupported = "Unsupported or ambiguous configuration syntax"
                InvalidValue = "Invalid value for %s"
                UnknownOwner = "An installed software record is unreadable. Cannot check configuration ownership."
                Unsafe = "Unsafe or unowned configuration destination"
                Changed = "The configuration changed during editing"
                Missing = "No installed configuration descriptor is available"
                Absent = "Not set"
                Hidden = "********"
                FileFields = %w(path description format creatable separator comments quotation caseSensitive sectionCaseSensitive flags allowEquals allowEmpty firstValueWins scopes includes blocks selectorSeparator forbiddenPrefixes entries)
                Operations = %w(addition update removal)
                RequestsField = "operations"
                Renamed = "renamedFrom"
                Deprecated = "deprecated"
                EntryFields = %w(keyword renamedFrom deprecated operations description type section default minimum maximum values enabledValue disabledValue multiple separator units operator padding)
                Formats = %w(ini directive assignment keyvalue)
                Types = %w(boolean integer decimal string enumeration path directory address hostname port size duration list secret flag relativepath)
                MaximumBytes = 4194304
                PathPart = /\A[a-zA-Z0-9_+.-]+\z/
                Keyword = /\A[A-Za-z_][A-Za-z0-9_.-]*\z/
                Controls = /[[:cntrl:]]/
            end

            getter files = Array(ConfigFile).new

            def self.invalid : NoReturn
                raise ArgumentError.new(Default::Invalid)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Repeated identifiers start records at the current indentation level.
            def self.groups(lines : Array(Core::Data::Line), keys : Array(String))
                records = Array(Hash(String, Core::Data::Line)).new

                lines.each do |line|
                    key, separator, value = line.text.partition(':')

                    if separator.empty? || !keys.includes?(key)
                        invalid
                    end
                    if key == keys.first
                        records << Hash(String, Core::Data::Line).new
                    end
                    if records.empty? || records.last.has_key?(key)
                        invalid
                    end
                    field = Core::Data::Line.new(value.strip, line.number)
                    field.children.concat(line.children)
                    if !field.children.empty? && !field.text.empty?
                        invalid
                    end
                    records.last[key] = field
                end
                if records.empty?
                    invalid
                end
                records
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.fromData(content : String, source : String)
                data = Core::Data.parse(content, source)
                data.validateSections("FILES")
                config = new

                groups((data.section("FILES") || invalid).children, Default::FileFields).each do |fields|
                    file = ConfigFile.new(data, fields)

                    if config.files.any? { |other| other.path == file.path }
                        invalid
                    end
                    groups(fields["entries"].children, Default::EntryFields).each do |entryFields|
                        entry = Entry.new(data, entryFields, file.format)

                        if file.entries.any? { |other| file.grammar.key(other.keyword) == file.grammar.key(entry.keyword) && file.grammar.sectionKey(other.section) == file.grammar.sectionKey(entry.section) }
                            invalid
                        end
                        if file.grammar.reserved?(entry.keyword) || (entry.kind == "flag" && !file.grammar.flags)
                            invalid
                        end
                        file.entries << entry
                    end
                    config.files << file
                end
                config
            rescue
                raise ArgumentError.new("#{Default::Invalid} (#{source.inspect})")
            end

            def self.value(data, fields, key, fallback = nil)
                unless line = fields[key]?
                    return fallback
                end
                unless line.children.empty?
                    invalid
                end
                value = data.scalar(line)

                if Default::Controls.matches?(value)
                    invalid
                end
                value
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.flag(data, fields, key)
                case value(data, fields, key, "false")
                when "true" then true
                when "false" then false
                else invalid
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.safePath?(path : String)
                path.starts_with?("/etc/") && path[5..].split('/').all? { |part| Default::PathPart.matches?(part) && part != "." && part != ".." }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
