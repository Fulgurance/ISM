module ISM
    class CommandLine
        # Cache plain recipe declarations only, before applying any local settings.
        # Increase the format number whenever the parser or the stored fields change.
        class CatalogueData
            Filename = "Catalogue.data"
            Header = "ISM-DATA-1\n"
            Limit = 32 * 1024 * 1024
            MaxRecord = 1024 * 1024
            @records = Hash(String, String).new
            @dirty = false
            @path : String

            def initialize(root : String, @writable : Bool)
                @path = File.join(root, Path::RuntimeDataDirectory, Filename)
                read
            end

            private def read
                info = File.info?(@path, follow_symlinks: false)
                return unless info && info.file? && info.size <= Limit && info.owner_id == LibC.geteuid.to_s
                return unless (info.permissions.value & 0o077) == 0
                File.open(@path) do |file|
                    return if info.size < Header.bytesize + 128
                    return unless file.info.same_file?(info) && file.read_string(Header.bytesize) == Header
                    digest = file.read_string(128)
                    bytes = file.read_string(info.size - Header.bytesize - 128)
                    return unless Digest::SHA512.hexdigest(bytes) == digest
                    input = IO::Memory.new(bytes)
                    until input.pos == input.size
                        stamp = text(input)
                        @records[stamp] = text(input)
                    end
                end
            rescue IO::Error | ArgumentError | OverflowError
                @records.clear
            end

            private def write(io, value : Int32)
                io.write_bytes(value, IO::ByteFormat::LittleEndian)
            end

            private def write(io, value : String)
                write(io, value.bytesize)
                io << value
            end

            private def write(io, values : Array)
                write(io, values.size)
                values.each { |value| write(io, value) }
            end

            private def write(io, dependency : Software::Dependency)
                write(io, dependency.port)
                write(io, dependency.name)
                write(io, dependency.versionDescriptor)
                write(io, dependency.options)
            end

            private def write(io, option : Software::Option)
                write(io, option.name)
                write(io, option.description)
                write(io, option.active ? 1 : 0)
                write(io, option.declaredDependencies)
                write(io, option.declaredKernelDependencies)
            end

            private def write(io, group : Software::Information::OptionGroup)
                write(io, group.name)
                write(io, group.defaultOption)
                write(io, group.minimum)
                write(io, group.maximum || -1)
                write(io, group.options)
            end

            private def number(io)
                io.read_bytes(Int32, IO::ByteFormat::LittleEndian)
            end

            private def text(io)
                length = number(io)
                raise IO::Error.new("Invalid catalogue field") unless 0 <= length <= MaxRecord && length <= io.size - io.pos
                io.read_string(length)
            end

            private def array(io, &block : -> T) : Array(T) forall T
                count = number(io)
                raise IO::Error.new("Invalid catalogue count") unless 0 <= count <= (io.size - io.pos) // 4
                Array(T).new(count) { yield }
            end

            private def strings(io)
                array(io) { text(io) }
            end

            private def dependencies(io)
                array(io) { Software::Dependency.new(text(io), text(io), text(io), strings(io)) }
            end

            private def decode(record, digest)
                io = IO::Memory.new(record)
                return nil unless text(io) == digest
                software = Software::Information.new(text(io), text(io), text(io), strings(io), text(io), text(io))
                software.dependencies = dependencies(io)
                software.kernelDependencies = strings(io)
                software.options = array(io) do
                    Software::Option.new(text(io), text(io), number(io) == 1, dependencies(io), strings(io))
                end
                software.uniqueDependencies = array(io) { strings(io) }
                software.optionGroups = array(io) do
                    name, fallback, minimum, maximum = text(io), text(io), number(io), number(io)
                    Software::Information::OptionGroup.new(name, fallback, minimum, maximum == -1 ? nil : maximum, strings(io))
                end
                software.selectedDependencies = strings(io)
                software.allowCodependencies = strings(io)
                software.indexKernelFiles { }
                software if io.pos == io.size
            rescue IO::Error | ArgumentError | OverflowError
                nil
            end

            def known?(stamp)
                @records.has_key?(stamp)
            end

            def fetch(path, stamp)
                return yield unless stamp
                record = @records[stamp]?
                return yield unless record || @writable
                return yield if record && record.empty?
                digest = Digest::SHA512.hexdigest(File.read(path))
                if record && (cached = decode(record, digest))
                    return cached if stamp.starts_with?("#{cached.port}/#{cached.name}/#{cached.version}\t")
                end
                software = yield
                return software if !@writable || software.isSystemComponent
                # A marker keeps special recipes lazy while requiring the live parser.
                if software.conditions || software.options.any?(&.conditions) ||
                   !software.resources.empty? || !software.providedEnvironment.empty? ||
                   !software.installedFiles.empty? || !software.appliedPatches.empty? || !software.buildEnvironmentDigest.empty? ||
                   !software.builtExcludedDependencies.empty? || !software.builtAdditionalDependencies.empty?
                    @records[stamp] = ""
                    @dirty = true
                    return software
                end
                io = IO::Memory.new
                write(io, digest)
                write(io, software.port)
                write(io, software.name)
                write(io, software.version)
                write(io, software.architectures)
                write(io, software.description)
                write(io, software.website)
                write(io, software.declaredDependencies)
                write(io, software.declaredKernelDependencies)
                write(io, software.options)
                write(io, software.uniqueDependencies)
                write(io, software.optionGroups)
                write(io, software.selectedDependencies)
                write(io, software.allowCodependencies)
                if io.size <= MaxRecord
                    @records[stamp] = io.to_s
                    @dirty = true
                end
                software
            end

            def publish(current)
                return if File.symlink?(@path)
                size = @records.size
                @records.reject! { |key, _| !current.includes?(key) }
                return unless @dirty || @records.size != size
                io = IO::Memory.new
                @records.each do |key, record|
                    write(io, key)
                    write(io, record)
                    return if io.size + Header.bytesize + 128 > Limit
                end
                File.tempfile(".catalogue-", ".tmp", dir: File.dirname(@path)) do |file|
                    file.chmod(0o600)
                    file << Header << Digest::SHA512.hexdigest(io.to_slice)
                    file.write(io.to_slice)
                    file.flush
                    File.rename(file.path, @path)
                ensure
                    File.delete?(file.path)
                end
            rescue IO::Error
                # Optional on read-only systems.
            end
        end
    end
end
