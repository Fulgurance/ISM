module ISM

    module Core

        module Notification

            # Return a failing status after displaying all mismatches, including excluded patches.
            def self.showPatches(software : ISM::Software::Information, installed : ISM::Software::Information?) : Bool
                return PatchDisplay.new(software: software).show(installed: installed)
            end

            class PatchDisplay

                include CatalogueDisplay

                module Default

                    Selected = "Selected patches"
                    Excluded = "Excluded patches"
                    Common = "Patch properties"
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
                    Order = "Order"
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
                    Indent = "    "
                    Detail = "        "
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
                        @information = PatchInformation.loadConfiguration(path: "#{prefix}#{PatchInformation::Default::DescriptorExtension}")
                        @checksum = Digest::SHA512.hexdigest(PatchInformation.readRegular(path: path))
                    end

                    def verified : Bool
                        return @checksum == @information.checksum.downcase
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
                @common : Array(Field)

                def initialize(@software : ISM::Software::Information)
                    entries = PatchInformation.patchFiles(software: @software).map do |path, local|
                        Inspection.new(path: path, local: local)
                    end

                    @entries = PatchInformation.ordered(entries: entries)
                    @selected = PatchInformation.selectEntries(all: @entries, software: @software)
                    @excluded = @entries - @selected
                    @titles = @entries.to_h { |entry| {entry.information.id, entry.information.title} }
                    @common = commonFields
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
                end

                # Print shared values once across the complete version, including excluded entries.
                def show(installed : ISM::Software::Information?) : Bool
                    puts
                    title(software: @software)

                    if @entries.empty?
                        puts Default::None
                    elsif !@common.empty?
                        if !@selected.empty? && !@excluded.empty?
                            heading(text: Default::Common)
                        elsif @selected.empty?
                            heading(text: Default::Excluded)
                        else
                            heading(text: Default::Selected)
                        end

                        puts
                        fields(values: @common, indent: Default::Indent)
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
                end

                private def heading(text : String)
                    puts
                    puts text.colorize(Colour::Default::Green)
                end

                private def source(local : Bool) : Field
                    return Field.new(Default::Source, local ? Default::Local : Default::Port, Colour::Default::Purple)
                end

                # A matching status can be shared even when the patch digests differ.
                private def properties(entry : Inspection) : Array(Field)
                    info = entry.information
                    upstream = info.upstreamStatus.presence || PatchInformation::Default::Unknown
                    statusColour = upstream == PatchInformation::Default::Unknown ? Colour::Default::DarkGray : Colour::Default::Purple
                    checksum = entry.verified ? Default::Verified : Default::Mismatch
                    checksumColour = entry.verified ? Colour::Default::Green : Colour::Default::SoftRed

                    return [
                        source(local: entry.local),
                        Field.new(Default::Strip, info.stripLevel.to_s, Colour::Default::Amber),
                        Field.new(Default::Upstream, printable(upstream), statusColour),
                        Field.new(Default::Checksum, checksum, checksumColour)
                    ]
                end

                # Each property is independent. A local addition need not repeat an identical strip level.
                private def commonFields : Array(Field)
                    if @entries.empty?
                        return Array(Field).new
                    end

                    common = properties(entry: @entries.first)
                    @entries.each do |entry|
                        common &= properties(entry: entry)
                        if common.empty?
                            break
                        end
                    end

                    return common
                end

                private def section(text : String, entries : Array(Inspection))
                    if entries.empty?
                        return
                    end

                    if @common.empty? || entries.size != @entries.size
                        heading(text: text)
                    end

                    entries.each do |entry|
                        showEntry(entry: entry)
                    end
                end

                # Keep source beside order and date. Print only differing properties on the next line.
                private def showEntry(entry : Inspection)
                    info = entry.information
                    puts
                    wrapped(value: printable(info.title), indent: Default::Indent, colour: Colour::Default::Purple)
                    different = properties(entry: entry) - @common
                    details = different.select { |field| field.label == Default::Source }
                    details << Field.new(Default::Order, info.order.to_s, Colour::Default::Amber)

                    if !info.date.empty?
                        details << Field.new(Default::Date, printable(info.date), Colour::Default::Blue)
                    end

                    if !info.category.empty?
                        colour = info.category.compare(Default::Security, case_insensitive: true) == 0 ? Colour::Default::SoftRed : Colour::Default::Purple
                        details << Field.new(Default::Category, printable(info.category), colour)
                    end

                    fields(values: details)
                    fields(values: different.reject { |field| field.label == Default::Source })
                    attributes(info: info)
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
                end

                private def attribute(label : String, value : String, colour = Colour::Default::Purple)
                    if !value.empty?
                        fields(values: [Field.new(label, printable(value), colour)])
                    end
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
                end

            end

        end

    end

end
