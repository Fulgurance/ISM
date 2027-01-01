module ISM

    class CommandLine

        class CatalogueData

            @records = Hash(String, String).new
            @inputs = Hash(String, String).new
            @previous : String?
            @generation : String?
            @target : String
            alias E = ISM::Core::TaskProgram::Default

            def initialize(root : String, @writable : Bool)
                @target = ISM::Error.guard { File.realpath(root) }

                ISM::Error.guard do
                    if pair = Integrity.readCatalogue(target: @target)
                        raw, key = pair
                        @previous = Digest::SHA512.hexdigest(raw)
                        snapshot(raw: raw, key: key)
                    end
                end
            end

            private def snapshot(raw : String, key : String)
                if raw.bytesize <= Integrity::Default::SignatureBytes * 2
                    raise IO::Error.new(Default::Invalid)
                end

                fd = LibC.createCommandFile(name: Default::Memory, flags: E::LegacyMemory)

                if fd < 0
                    reason = Errno.value

                    unless {Errno::ENOSYS, Errno::EINVAL}.includes?(reason)
                        raise IO::Error.new(Default::Invalid)
                    end

                    ISM::Log.event(kind: Default::Event, status: Default::Private, detail: reason.to_s)
                    return read(bytes: raw.to_slice, key: key)
                end

                file = IO::FileDescriptor.new(fd)
                file.write(raw.to_slice)
                file.flush

                if LibC.fcntl(fd, E::AddSeals, E::Seals) != 0
                    raise IO::Error.new(Default::Invalid)
                end

                seals = LibC.fcntl(fd, E::GetSeals, 0)

                if seals.negative? || (seals & E::Seals) != E::Seals
                    raise IO::Error.new(Default::Invalid)
                end

                size = raw.bytesize
                address = LibC.mmap(nil, size, LibC::PROT_READ, LibC::MAP_SHARED, fd, 0)

                if address.address == LibC::SizeT::MAX
                    raise IO::Error.new(Default::Invalid)
                end

                begin
                    ISM::Log.event(kind: Default::Event, status: Default::Sealed)
                    read(bytes: Bytes.new(address.as(UInt8*), size, read_only: true), key: key)
                ensure
                    LibC.munmap(address, size)
                end
            rescue failure
                ISM::Error.propagate(failure)
            ensure
                file.try(&.close)
            end

            private def read(bytes : Bytes, key : String)
                length = Integrity::Default::SignatureBytes * 2
                signature = String.new(bytes[0, length])
                body = bytes[length..]
                message = Default::Domain + Digest::SHA512.hexdigest(@target) + Digest::SHA512.hexdigest(body)

                unless key.bytesize == Integrity::Default::SeedBytes * 2 && Default::Hex.matches?(key) && Default::Hex.matches?(signature)
                    raise IO::Error.new(Default::Invalid)
                end

                unless Integrity::Signing.valid?(publicKey: key.hexbytes, message: message, signature: signature)
                    raise IO::Error.new(Default::Invalid)
                end

                input = IO::Memory.new(body, writable: false)

                unless text(io: input) == Default::Header
                    return
                end

                @generation = text(io: input)

                until input.pos == input.size
                    stamp = text(io: input)

                    if @records.has_key?(stamp)
                        raise IO::Error.new(Default::Invalid)
                    end

                    @records[stamp] = text(io: input)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def track(stamp : String, content : String)
                if @inputs.has_key?(stamp)
                    raise IO::Error.new(Default::Invalid)
                end

                if @records[stamp]?.try(&.presence)
                    @inputs[stamp] = String.new
                else
                    @inputs[stamp] = content
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def write(io, value : Int32)
                io.write_bytes(value, IO::ByteFormat::LittleEndian)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def write(io, value : String)
                write(io, value.bytesize)
                io << value
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def write(io, values : Array)
                write(io, values.size)
                values.each { |value| write(io, value) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def write(io, dependency : Software::Dependency)
                write(io, dependency.port)
                write(io, dependency.name)
                write(io, dependency.versionDescriptor)
                write(io, dependency.options)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def write(io, option : Software::Option)
                write(io, option.name)
                write(io, option.description)
                write(io, option.active ? 1 : 0)
                write(io, option.declaredDependencies)
                write(io, option.declaredBuildDependencies)
                write(io, option.declaredKernelDependencies)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def write(io, group : Software::Information::OptionGroup)
                write(io, group.name)
                write(io, group.defaultOption)
                write(io, group.minimum)
                write(io, group.maximum || -1)
                write(io, group.options)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def number(io)
                io.read_bytes(Int32, IO::ByteFormat::LittleEndian)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def text(io)
                length = number(io)

                unless 0 <= length <= Default::MaxRecord && length <= io.size - io.pos
                    raise IO::Error.new("Invalid catalogue field")
                end
                io.read_string(length)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def array(io, &block : -> T) : Array(T) forall T
                count = number(io)

                unless 0 <= count <= (io.size - io.pos) // 4
                    raise IO::Error.new("Invalid catalogue count")
                end
                Array(T).new(count) { yield }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def strings(io)
                array(io) { text(io) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def dependencies(io)
                array(io) { Software::Dependency.new(text(io), text(io), text(io), strings(io)) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def decode(record)
                io = IO::Memory.new(record)

                software = Software::Information.new(text(io), text(io), text(io), strings(io), text(io), text(io))
                software.dependencies = dependencies(io)
                software.declaredBuildDependencies = dependencies(io)
                software.kernelDependencies = strings(io)

                software.options = array(io) do
                    option = Software::Option.new(name: text(io), description: text(io), active: number(io) == 1, dependencies: dependencies(io))
                    option.declaredBuildDependencies = dependencies(io)
                    option.kernelDependencies = strings(io)
                    option
                end

                software.uniqueDependencies = array(io) { strings(io) }

                software.optionGroups = array(io) do
                    name, fallback, minimum, maximum = text(io), text(io), number(io), number(io)
                    Software::Information::OptionGroup.new(name, fallback, minimum, maximum == -1 ? nil : maximum, strings(io))
                end

                software.selectedDependencies = strings(io)
                software.allowCodependencies = strings(io)

                sections = Hash(String, Array(String)).new

                array(io) do
                    section = text(io)
                    sections[section] = strings(io)
                end

                unless sections.empty?
                    software.resources = sections
                    Mirror.selection(software: software)
                    software.validateDeclarations
                end

                software.indexKernelFiles { }

                if io.pos == io.size
                    software
                end
            rescue IO::Error | ArgumentError | OverflowError
                nil
            end

            def known?(stamp)
                @records[stamp]?.try { |entry| !entry.empty? && entry.byte_at(0) == 0 } || false
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fetch(path : String, stamp : String)
                record = @records[stamp]?
                content = @inputs[stamp]

                if record && !record.empty?
                    cached = decode(record: record.byte_slice(1))

                    unless cached
                        raise IO::Error.new(Default::Invalid)
                    end

                    return cached
                end

                software = Software::Information::Parser.fromSnapshot(path: File.expand_path(path), content: content)

                if !@writable || !record.nil?
                    return software
                end

                # Complex declarations always go through the live parser.
                if software.conditions || software.options.any?(&.conditions) ||
                   !software.providerFingerprint.empty? || !software.providedEnvironment.empty? ||
                   !software.installedFiles.empty? || !software.appliedPatches.empty? || !software.buildEnvironmentDigest.empty? ||
                   !software.builtExcludedDependencies.empty? || !software.builtAdditionalDependencies.empty?
                    @records[stamp] = ""
                    return software
                end

                io = IO::Memory.new

                io.write_byte(software.resources.empty? ? 0_u8 : 1_u8)
                write(io, software.port)
                write(io, software.name)
                write(io, software.version)
                write(io, software.architectures)
                write(io, software.description)
                write(io, software.website)
                write(io, software.declaredDependencies)
                write(io, software.declaredBuildDependencies)
                write(io, software.declaredKernelDependencies)
                write(io, software.options)
                write(io, software.uniqueDependencies)
                write(io, software.optionGroups)
                write(io, software.selectedDependencies)
                write(io, software.allowCodependencies)
                write(io: io, value: software.resources.size)

                software.resources.each do |section, rows|
                    write(io: io, value: section)
                    write(io: io, values: rows)
                end

                @records[stamp] = io.size <= Default::MaxRecord ? io.to_s : ""

                software
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def publish(generation : String)
                @records.reject! { |key, _| !@inputs.has_key?(key) }

                unless @writable && @generation != generation
                    return
                end

                io = IO::Memory.new

                write(io: io, value: Default::Header)
                write(io: io, value: generation)

                @inputs.each_key do |key|
                    write(io: io, value: key)
                    write(io: io, value: @records[key])

                    if io.size + Integrity::Default::SignatureBytes * 2 > Default::Limit
                        raise IO::Error.new(Default::Invalid)
                    end
                end

                Integrity.publishCatalogue(target: @target, body: io.to_s, previous: @previous)
            rescue failure
                ISM::Error.propagate(failure)
            end
        end
    end
end
