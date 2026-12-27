module ISM
    class CommandLine
        # Cache plain recipe declarations only, before applying any local settings.
        # Increase the format number whenever the parser or the stored fields change.
        class CatalogueData
            Filename = "Catalogue.data"
            Header = "ISM-DATA-4\n"
            Limit = 32 * 1024 * 1024
            MaxRecord = 1024 * 1024
            @records = Hash(String, String).new
            @dirty = false
            @path : String

            def initialize(root : String, @writable : Bool)
                @path = File.join(root, Path::RuntimeDataDirectory, Filename)

                ISM::Error.guard { read }
            end

            private def read
                info = File.info?(@path, follow_symlinks: false)

                unless info && info.file? && info.size <= Limit && info.owner_id == LibC.geteuid.to_s
                    return
                end
                unless (info.permissions.value & 0o077) == 0
                    return
                end
                File.open(@path) do |file|
                    if info.size < Header.bytesize + 128
                        return
                    end
                    unless file.info.same_file?(info) && file.read_string(Header.bytesize) == Header
                        return
                    end

                    digest = file.read_string(128)
                    bytes = file.read_string(info.size - Header.bytesize - 128)

                    unless Digest::SHA512.hexdigest(bytes) == digest
                        return
                    end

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

                unless 0 <= length <= MaxRecord && length <= io.size - io.pos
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

            private def decode(record, digest)
                io = IO::Memory.new(record)

                unless text(io) == digest
                    return nil
                end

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

                software.indexKernelFiles { }
                if io.pos == io.size
                    software
                end
            rescue IO::Error | ArgumentError | OverflowError
                nil
            end

            def known?(stamp)
                @records.has_key?(stamp)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fetch(path, stamp)
                unless stamp
                    return yield
                end

                record = @records[stamp]?

                unless record || @writable
                    return yield
                end
                if record && record.empty?
                    return yield
                end

                digest = Digest::SHA512.hexdigest(File.read(path))

                if record && (cached = decode(record, digest))
                    if stamp.starts_with?("#{cached.port}/#{cached.name}/#{cached.version}\t")
                        return cached
                    end
                end

                software = yield

                if !@writable
                    return software
                end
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
                write(io, software.declaredBuildDependencies)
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
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def publish(current)
                if File.symlink?(@path)
                    return
                end

                size = @records.size

                @records.reject! { |key, _| !current.includes?(key) }
                unless @dirty || @records.size != size
                    return
                end

                io = IO::Memory.new

                @records.each do |key, record|
                    write(io, key)
                    write(io, record)
                    if io.size + Header.bytesize + 128 > Limit
                        return
                    end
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
