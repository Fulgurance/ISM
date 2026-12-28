module ISM::Core::SystemCalls

    alias D = Default
    alias Paint = Colour::Default

    @[Link(ldflags: "-l:libseccomp.so.2")]
    lib Native
        fun resolve = seccomp_syscall_resolve_num_arch(arch : UInt32, number : Int32) : UInt8*
    end

    private def self.lookup(query)
        if number = query.to_i?
            if number < 0
                raise ArgumentError.new(D::Invalid)
            end

            result = Native.resolve(0_u32, number)

            if result.null?
                raise ArgumentError.new(D::Invalid)
            end

            name = String.new(result)
            LibC.free(result)
            return {name, number}
        end

        name = query.downcase
        number = CallFilter::Native.number(name)

        if number < 0
            raise ArgumentError.new(D::Invalid)
        end

        {name, number}
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.entries
        Ism.ports.each do |port|
            root = port.directoryPath

            unless Component.descriptor(root: root, expected: port.name, kind: "Port")["CATALOGUE"]? == [D::Kind]
                next
            end

            Dir.children(root).sort.each do |name|
                if name.starts_with?(".") || name == Filename::Information
                    next
                end

                directory = File.join(root, name)

                if File.info(directory, follow_symlinks: false).directory?
                    yield port.name, name, Component.descriptor(root: directory, expected: name, kind: "Catalogue")
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.search(query)
        needle = query.strip.downcase
        matches = Set(String).new

        if needle.empty?
            raise ArgumentError.new(D::Invalid)
        end

        Display.heading(text: "System calls")
        Interface.field(label: "Search", value: needle.inspect, colour: Paint::Purple)

        entries do |port, name, fields|
            description = fields["DESCRIPTION"].first

            if name.includes?(needle) || description.downcase.includes?(needle)
                if matches.add?("#{name}/#{description}")
                    Interface.field(label: name, value: description, colour: Paint::Green)
                end
            end
        end

        if matches.empty?
            CallFilter::Default::Commands.sort.each do |name|
                if name.includes?(needle) && matches.add?(name)
                    Interface.paragraph(text: name)
                end
            end
        end

        Interface.field(label: "Matches", value: matches.size.to_s, colour: Paint::Green)
        puts Interface.hint(text: "    Run ism security syscall show socket for details.")
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.show(query)
        provider, _, request = query.rpartition(':')
        name, number = lookup(query: request)
        choices = Hash(String, Component::Fields).new

        entries do |port, key, fields|
            if name == key && (provider.empty? || port.compare(provider, case_insensitive: true) == 0)
                choices[port] = fields
            end
        end

        if choices.values.uniq.size > 1
            raise ArgumentError.new(D::Conflict % choices.keys.join(", "))
        end

        Display.heading(text: "System call")
        Interface.field(label: "Name", value: name, colour: Paint::Purple)
        Interface.field(label: "Architecture", value: {{ flag?(:x86_64) ? "x86_64" : "native" }})
        Interface.field(label: "Number", value: number.to_s)

        if !provider.empty? && choices.empty?
            raise ArgumentError.new(D::Invalid)
        end

        if fields = choices.values.first?
            Interface.paragraph(text: fields["DESCRIPTION"].first)

            D::Details.each do |key|
                fields[key]?.try &.each { |line| Interface.field(label: key.capitalize, value: line) }
            end

            Interface.field(label: "Catalogue", value: choices.keys.join(", "), colour: Paint::Purple)
        else
            Interface.paragraph(text: D::Missing)
        end

        if name == "socket" || name == "socketpair"
            Display.heading(text: "Compilation restrictions")
            Interface.field(label: "Domain", value: "AF_UNIX", colour: Paint::Green)
            Interface.paragraph(text: "Only local sockets are available when system-call filtering is active.")
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.usage(query)
        name, _ = lookup(query: query)
        count = 0

        Display.heading(text: "System call permissions")
        Interface.field(label: "Name", value: name, colour: Paint::Purple)
        Interface.field(label: "Source", value: "Signed installation records")

        Ism.installedSoftwares.each do |item|
            path = item.installedFilePath
            record = Integrity.authenticate(path: path, content: PatchInformation.readRegular(path: path))

            if record.compilationGrants.empty?
                next
            end

            matches = CallFilter::Grants.from_json(record.compilationGrants).select { |_, calls| calls.any? { |call| call.partition(':').first == name } }

            unless matches.empty?
                count += 1

                Display.heading(text: item.fullVersionName)

                matches.each_key do |key|
                    phase, _, command = key.partition('/')

                    Interface.field(label: phase.capitalize, value: command, colour: Paint::Green)
                end
            end
        end

        Interface.field(label: "Matches", value: count.to_s)
        Interface.paragraph(text: "Grants show permission, not observed use. Builds without individual records are excluded.")
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.generate(directory, measurements)
        recipe = PatchInformation.readRegular(path: File.join(directory, "Installer.cr"))
        digest = Digest::SHA512.hexdigest(recipe.lines.join('\n'))
        grants = CallFilter::Grants.new
        passes = Set(String).new

        limits = Hash(String, Hash(String, Set(String))).new
        directory = File.expand_path(directory)
        expected = "@#{File.basename(File.dirname(File.dirname(directory)))}:#{File.basename(File.dirname(directory))}-#{File.basename(directory)}"
        selection = measurements || Measurement.locate(software: expected, installer: digest)
        source = Measurement.read(directory: selection)
        context = source.map { |row| {row[:software], row[:installer], row[:architecture], row[:pass], row[:options], row[:environment], row[:backend]} }.uniq

        unless context.size == 1 && context.first[0] == expected && context.first[1] == digest && context.first[2] == CallFilter::Default::Architecture
            raise ArgumentError.new(Measurement::Default::Invalid)
        end

        source.each do |row|
            phase, _, command = row[:command].partition('/')

            unless CallFilter::Default::Phases.includes?(phase) && CallFilter::Default::Identifier.matches?(command)
                next
            end

            pass = row[:pass]
            key = "#{phase}/#{command}::#{pass}"
            counts = row[:counters]
            calls = grants[key] ||= [] of String
            arguments = limits[key] ||= Hash(String, Set(String)).new

            passes << pass

            Measurement::Default::Calls.times do |index|
                total = counts.fetch(index, 0_u64)
                failures = counts.fetch(index + Measurement::Default::Calls, 0_u64)

                if total <= failures
                    next
                end

                name = lookup(query: index.to_s).first

                unless CallFilter::Default::Commands.includes?(name)
                    raise ArgumentError.new(D::Unknown % name)
                end

                calls << name

                if position = Measurement::Default::Arguments.index(name)
                    values = arguments[name] ||= Set(String).new
                    offset = Measurement::Default::Calls * 2 + position * Measurement::Default::Width

                    Measurement::Default::Width.times do |value|
                        unless counts.has_key?(offset + value)
                            next
                        end

                        if name.starts_with?("socket") && value == 1
                            values << "AF_UNIX"
                        elsif !name.starts_with?("socket") && value <= 5
                            CallFilter::Default::ProtectionBits.each do |label, mask|
                                if value == mask || (mask > 0 && (value.to_u64 & mask) != 0)
                                    values << label
                                end
                            end
                        else
                            raise ArgumentError.new(D::Unknown % name)
                        end
                    end
                end
            end
        end

        if grants.empty? || grants.values.any?(&.empty?)
            raise ArgumentError.new(D::NoData)
        end

        puts "FORMATVERSION\n    #{CallFilter::Default::Version}\nARCHITECTURE\n    #{CallFilter::Default::Architecture}\nINSTALLER\n    #{digest}\nPASSES\n    #{passes.to_a.sort.join(' ')}"

        CallFilter::Default::Phases.each do |phase|
            puts phase

            grants.each do |key, calls|
                if key.starts_with?("#{phase}/")
                    command, condition, pass = key.partition('/').last.split(':')

                    puts "    command: #{command}"

                    unless condition.empty?
                        puts "    option: #{condition}"
                    end

                    puts "    passes: #{pass}\n    calls:"

                    calls.uniq.sort.each { |call| puts "        #{call}" }

                    limits[key].each do |name, values|
                        puts "    #{name}:\n        #{CallFilter::Default::Arguments[name]}: #{values.to_a.sort.join(' ')}"
                    end
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
