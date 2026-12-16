module ISM
    module Core
        # Adapts section headings and inline fields to the typed INF reader.
        class FieldInf
            SecuritySections = {"DEFAULTCONFIGURATION" => "DEFAULT_CONFIGURATION", "DESCRIPTORS" => "DESCRIPTORS"}
            SettingsSections = {
                "GENERAL" => %w(rootPath securityPolicy securitySeverity defaultMirror buildKernelOptionsAsModule autoBuildKernel autoDeployServices makeOptions buildOptions),
                "SYSTEM" => %w(systemTargetArchitecture systemTargetVendor systemTargetOs systemTargetAbi systemTarget systemName systemFullName systemId systemRelease systemCodeName systemDescription systemVersion systemVersionId systemAnsiColor systemCpeName systemHomeUrl systemSupportUrl systemBugReportUrl systemPrivacyPolicyUrl systemBuildId systemVariant systemVariantId),
            }
            DefaultFields = %w(fileUser fileGroup fileMode directoryUser directoryGroup directoryMode capabilities acl selinux)
            DescriptorFields = %w(target type user group mode capabilities acl selinux)

            def initialize(content : String, @source : String)
                @lines = Data.parse(content, @source).lines
            end

            def securityMap : Data
                sections = @lines.map do |section|
                    name = SecuritySections[section.text]? || invalid(section, "Unknown security map section")
                    entry = Data::Line.new(name, section.number)
                    if name == "DESCRIPTORS"
                        descriptor = nil
                        section.children.each do |child|
                            field = fieldName(child)
                            if field == "target"
                                descriptor = Data::Line.new("ENTRY", child.number)
                                entry.children << descriptor
                            end
                            current = descriptor || invalid(child, "Expected target:")
                            current.children << fieldEntry(child, DescriptorFields)
                        end
                    else
                        entry.children.concat(section.children.map { |child| fieldEntry(child, DefaultFields) })
                    end
                    entry
                end
                document = Data.new(sections, @source)
                document.validateSections("DEFAULT_CONFIGURATION", "DESCRIPTORS")
                return document
            end

            def settings : Data
                permitted = SettingsSections.values.flatten
                legacy = permitted.map { |name| nativeName(name) }
                # Preserve existing settings until they are written in the new format.
                return Data.new(@lines, @source) if @lines.all? { |line| legacy.includes?(line.text) }

                fields = Array(Data::Line).new
                seen = Set(String).new
                @lines.each do |section|
                    allowed = SettingsSections[section.text]? || invalid(section, "Unknown settings section")
                    invalid(section, "Repeated settings section") unless seen.add?(section.text)
                    fields.concat(section.children.map { |child| fieldEntry(child, allowed, emptyString: true) })
                end
                return Data.new(fields, @source)
            end

            def writeSecurityMap(io : IO)
                @lines.each_with_index do |section, index|
                    io.puts if index > 0
                    io.puts SecuritySections.key_for(section.text)
                    if section.text == "DESCRIPTORS"
                        section.children.each_with_index do |record, recordIndex|
                            io.puts if recordIndex > 0
                            writeFields(io, record.children, 1, DescriptorFields)
                        end
                    else
                        writeFields(io, section.children, 1, DefaultFields)
                    end
                end
            end

            def writeSettings(io : IO)
                SettingsSections.each_with_index do |(section, fields), index|
                    io.puts if index > 0
                    io.puts section
                    entries = @lines.select { |entry| fields.any? { |name| nativeName(name) == entry.text } }
                    writeFields(io, entries, 1, fields)
                end
            end

            private def fieldName(line : Data::Line) : String
                name, delimiter, _ = line.text.partition(':')
                invalid(line, "Expected a camelCase field followed by a colon") if delimiter.empty?
                return name
            end

            private def fieldEntry(line : Data::Line, allowed : Array(String), emptyString = false) : Data::Line
                name = fieldName(line)
                invalid(line, "Unknown field #{name.inspect}") unless allowed.includes?(name)
                value = line.text.partition(':')[2].strip
                entry = Data::Line.new(nativeName(name), line.number)
                case name
                when "acl", "selinux", "permissions", "defaultChildPermissions"
                    invalid(line, "Expected an indented list or section") unless value.empty?
                    case name
                    when "acl"
                        entry.children.concat(line.children.map { |child| fieldEntry(child, %w(permissions defaultChildPermissions)) })
                    when "selinux"
                        entry.children.concat(line.children.map { |child| fieldEntry(child, %w(label)) })
                    else
                        entry.children.concat(line.children)
                    end
                else
                    invalid(line, "Expected an inline value") unless line.children.empty?
                    if !value.empty? || emptyString
                        entry.children << Data::Line.new(value, line.number)
                    end
                end
                return entry
            end

            private def writeFields(io : IO, entries : Array(Data::Line), depth : Int32, fields : Array(String))
                indentation = Data::Default::Indentation * depth
                labels = entries.map { |entry| fields.find! { |name| nativeName(name) == entry.text } }
                labels << "capabilities" if fields.includes?("capabilities")
                width = labels.max_of?(&.size) || 0
                fields.each do |name|
                    entry = entries.find { |candidate| candidate.text == nativeName(name) }
                    next unless entry || name == "capabilities"
                    io << indentation << name << ':'
                    if entry
                        case name
                        when "acl", "selinux"
                            io.puts
                            writeFields(io, entry.children, depth + 1, name == "acl" ? %w(permissions defaultChildPermissions) : %w(label))
                            next
                        when "permissions", "defaultChildPermissions"
                            io.puts
                            entry.children.each { |child| io.puts "#{indentation}#{Data::Default::Indentation}#{child.text}" }
                            next
                        else
                            if value = entry.children.first?
                                io << " " * (width - name.size + 1) << value.text unless value.text == %("")
                            end
                        end
                    end
                    io.puts
                end
            end

            private def nativeName(name : String) : String
                return name.underscore.upcase
            end

            private def invalid(line : Data::Line, message : String) : NoReturn
                raise Data::ParseError.new(Data::Default::InvalidData % {@source, line.number, message})
            end
        end
    end
end
