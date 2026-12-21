module ISM

    module Core

        module Notification

            # Return a failing status after displaying all mismatches, including excluded patches.
            def self.showPatches(software : ISM::Software::Information, installed : ISM::Software::Information?) : Bool
                return PatchDisplay.new(software: software).show(installed: installed)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            class PatchDisplay

                include CatalogueDisplay

                module Default

                    Selected = "Selected patches"
                    Excluded = "Excluded patches"
                    Applied = "Installed patch sequence"
                    None = "No patches."
                    Unavailable = "Original patch unavailable"
                    Blocked = "Patch application blocked by a SHA-512 mismatch."
                    Source = "Source"
                    Local = "Local"
                    Port = "Port"
                    Strip = "Strip level"
                    Upstream = "Upstream"
                    Checksum = "SHA-512"
                    Verified = "Verified"
                    Mismatch = "Mismatch"
                    Date = "Date"
                    Category = "Category"
                    Description = "Description"
                    Author = "Author"
                    Reference = "Reference"
                    Cves = "CVEs"
                    Architectures = "Architectures"
                    Required = "Requires"
                    Options = "Required options"
                    Exclusions = "Excluded options"
                    Security = "Security"
                    Indent = "  "
                    Detail = "      "
                    Gap = "    "
                    Separator = ", "

                end

                # Inspection keeps metadata and a digest only. It cannot supply installation input.
                class Inspection

                    getter information : PatchInformation
                    getter local : Bool
                    getter checksum : String

                    def initialize(path : String, @local : Bool)
                        prefix = path.chomp(PatchInformation::Default::PatchExtension)
                        @information = ISM::Error.guard { PatchInformation.loadConfiguration(path: "#{prefix}#{PatchInformation::Default::DescriptorExtension}") }
                        @checksum = ISM::Error.guard { Digest::SHA512.hexdigest(PatchInformation.readRegular(path: path)) }
                    end

                    def verified : Bool
                        return @checksum == @information.checksum.downcase
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

                # Keep uncoloured values for comparison and column measurement.
                struct Field

                    getter label : String
                    getter value : String
                    getter colour : ISM::Core::Colour::Value

                    def initialize(@label, @value, @colour)
                    end

                end

                @entries : Array(Inspection)
                @selected : Array(Inspection)
                @excluded : Array(Inspection)
                @titles : Hash(String, String)

                def initialize(@software : ISM::Software::Information)
                    entries = PatchInformation.patchFiles(software: @software).map do |path, local|
                        Inspection.new(path: path, local: local)
                    end

                    @entries = PatchInformation.ordered(entries: entries)
                    @selected = PatchInformation.selectEntries(all: @entries, software: @software)
                    @excluded = @entries - @selected
                    @titles = @entries.to_h { |entry| {entry.information.id, entry.information.title} }
                end

                # Wrap long descriptions and titles without losing indentation or colour.
                # Example: a source path can be wider than the whole terminal.
                private def wrapped(value : String, indent : String, colour : ISM::Core::Colour::Value, prefix : String = "")
                    width = Math.max(1, columns - indent.size)
                    remaining = value
                    lead = prefix

                    if lead.size >= width
                        puts "#{indent}#{lead.rstrip}"
                        lead = ""
                    end

                    while Terminal.displayWidth(text: remaining) > width - lead.size
                        limit = width - lead.size
                        part = Terminal.fit(text: remaining, width: limit)

                        if part.empty?
                            break
                        end

                        split = part.rindex(' ') || part.size

                        if split == 0
                            split = part.size
                        end

                        puts "#{indent}#{lead}#{remaining[0, split].colorize(colour)}"
                        remaining = remaining[split..].lstrip
                        lead = ""
                    end

                    puts "#{indent}#{lead}#{remaining.colorize(colour)}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def show(installed : ISM::Software::Information?) : Bool
                    puts
                    title(software: @software)

                    if @entries.empty?
                        puts Default::None
                    end

                    section(text: Default::Selected, entries: @selected)
                    section(text: Default::Excluded, entries: @excluded)

                    if installed
                        installedSequence(records: installed.appliedPatches)
                    end

                    verified = @entries.all? { |entry| entry.verified }

                    if !verified
                        puts
                        puts Default::Blocked.colorize(Colour::Default::SoftRed)
                    end

                    puts
                    return verified
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def heading(text : String)
                    puts
                    puts "  #{text.colorize(Colour::Default::Green)}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def source(local : Bool) : Field
                    return Field.new(Default::Source, local ? Default::Local : Default::Port, Colour::Default::Purple)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def properties(entry : Inspection) : Array(Field)
                    info = entry.information
                    upstream = info.upstreamStatus.presence || PatchInformation::Default::Unknown
                    statusColour = upstream == PatchInformation::Default::Unknown ? Colour::Default::DarkGray : Colour::Default::Purple
                    checksum = entry.verified ? Default::Verified : Default::Mismatch
                    checksumColour = entry.verified ? Colour::Default::Green : Colour::Default::SoftRed

                    return [
                        Field.new(Default::Strip, info.stripLevel.to_s, Colour::Default::Amber),
                        Field.new(Default::Upstream, printable(upstream), statusColour),
                        Field.new(Default::Checksum, checksum, checksumColour)
                    ]
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Preserve application order when local and port patches alternate.
                private def section(text : String, entries : Array(Inspection))
                    entries.each_with_index do |entry, index|
                        if index == 0 || entry.local != entries[index - 1].local
                            origin = entry.local ? Default::Local : Default::Port
                            heading(text: text == Default::Selected ? "#{origin} patches" : "#{text} (#{origin})")
                        end
                        info = entry.information
                        puts
                        number = (index + 1).to_s.ljust(4)
                        print Default::Indent, number.colorize(Colour::Default::Amber)
                        lines = Display.wrap(printable(info.title), Math.max(2, columns - number.size - 3))
                        puts lines.join("\n#{Default::Detail}").colorize(Colour::Default::Purple)
                        attributes(info: info)
                        details = [] of Field

                        if !info.date.empty?
                            details << Field.new(Default::Date, printable(info.date), Colour::Default::Blue)
                        end

                        if !info.category.empty?
                            colour = info.category.compare(Default::Security, case_insensitive: true) == 0 ? Colour::Default::SoftRed : Colour::Default::Purple
                            details << Field.new(Default::Category, printable(info.category), colour)
                        end

                        fields(values: details)
                        fields(values: properties(entry: entry))
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Resolve prerequisite names to their titles so identifiers stay internal.
                private def attributes(info : PatchInformation)
                    if info.description != info.title
                        attribute(label: Default::Description, value: info.description, colour: Colour::Default::Green)
                    end

                    attribute(label: Default::Cves, value: info.cves.join(Default::Gap))
                    attribute(label: Default::Author, value: info.author)
                    attribute(label: Default::Reference, value: info.referenceUrl)
                    attribute(label: Default::Architectures, value: info.architectures.join(Default::Separator))
                    attribute(label: Default::Options, value: info.options.join(Default::Separator))
                    attribute(label: Default::Exclusions, value: info.excludedOptions.join(Default::Separator))
                    required = info.requiredPatches.map { |id| @titles[id] }
                    attribute(label: Default::Required, value: required.join(Default::Separator))
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def attribute(label : String, value : String, colour = Colour::Default::Purple)
                    if !value.empty?
                        fields(values: [Field.new(label, printable(value), colour)])
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Measure plain text before applying colours. Move whole fields onto the next line.
                private def fields(values : Array(Field), indent : String = Default::Detail)
                    if values.empty?
                        return
                    end

                    used = 0
                    width = columns - indent.size

                    values.each do |field|
                        length = field.label.size + 2 + Terminal.displayWidth(text: field.value)

                        if used > 0 && used + Default::Gap.size + length > width
                            puts
                            used = 0
                        end

                        if length > width
                            wrapped(value: field.value, indent: indent, colour: field.colour, prefix: "#{field.label}: ")
                            next
                        end

                        if used == 0
                            print indent
                        else
                            print Default::Gap
                            used += Default::Gap.size
                        end

                        print "#{field.label}: #{field.value.colorize(field.colour)}"
                        used += length
                    end

                    if used > 0
                        puts
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Only associate an installed patch with a current title when its bytes and origin agree.
                private def installedSequence(records : Array(PatchInformation::Applied))
                    heading(text: Default::Applied)
                    puts

                    if records.empty?
                        puts "#{Default::Indent}#{Default::None}"
                    end

                    records.each_with_index do |record, index|
                        entry = @entries.find do |candidate|
                            candidate.local == record.local && candidate.information.id == record.id &&
                                candidate.verified && candidate.checksum == record.checksum.downcase
                        end

                        name = entry ? printable(entry.information.title) : Default::Unavailable
                        puts "#{Default::Indent}[#{(index + 1).to_s.colorize(Colour::Default::Green)}] #{name.colorize(Colour::Default::Purple)}"
                        fields(values: [source(local: record.local), Field.new(Default::Strip, record.stripLevel.to_s, Colour::Default::Amber)])
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
