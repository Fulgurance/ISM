module ISM::Core::Embedded

    alias Entry = Tuple(String, Int64, String)
    @@source : IO::FileDescriptor?
    @@manifest = ""
    @@files = {} of Tuple(UInt32, String) => File
    @@lock = Mutex.new

    # Open the running image before the manager drops its administrator credentials.
    def self.configure(manifest : String, source : IO::FileDescriptor = File.open(filename: Default::Executable))
        source.close_on_exec = true
        flags = LibC.fcntl(source.fd, LibC::F_GETFL, 0)

        unless flags >= 0 && (flags & Default::AccessMask) == LibC::O_RDONLY && source.info.file?
            raise IO::Error.new(Default::InvalidSource)
        end

        entries = Array(Entry).from_json(manifest)

        unless @@manifest.empty? && entries.map(&.first) == Default::Names &&
               entries.all? { |entry| entry[1] > 0 && entry[2].matches?(/\A[a-f0-9]{128}\z/) }
            raise IO::Error.new(Default::Invalid)
        end

        @@source = source
        @@manifest = manifest
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.sourceDescriptor
        @@source.try(&.fd) || raise IO::Error.new(Default::InvalidSource)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.manifest
        if @@manifest.empty?
            raise IO::Error.new(Default::Invalid)
        end

        @@manifest
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.copy(name, writer)
        entries = Array(Entry).from_json(manifest)
        index = Default::Names.index(name) || raise IO::Error.new(Default::Invalid)
        _, length, expected = entries[index]

        source = @@source || raise IO::Error.new(Default::InvalidSource)
        offset = source.info.size - entries[index..].sum { |entry| entry[1] }

        unless offset > 0
            raise IO::Error.new(Default::Invalid)
        end

        # The manager and coordinator share an open file description. Never share a seek offset.
        buffer = Bytes.new(Default::BlockSize)
        remaining = length

        while remaining > 0
            count = LibC.pread(source.fd, buffer.to_unsafe.as(Void*), Math.min(remaining, buffer.size), offset)

            if count < 0
                error = Errno.value

                if error == Errno::EINTR
                    next
                end

                raise IO::Error.from_os_error(message: Default::ReadFailure, os_error: error)
            elsif count == 0
                raise IO::Error.new(Default::ReadFailure)
            end

            writer.write(buffer[0, count.to_i])

            remaining -= count
            offset += count
        end

        writer.flush

        expected
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.checked(file, expected)
        unless Digest::SHA512.new.update(file).hexfinal == expected
            raise IO::Error.new(Default::Invalid)
        end

        file.rewind
        file.close_on_exec = true
        file
    rescue failure
        file.close
        ISM::Error.propagate(failure)
    end

    private def self.filesystem(name)
        temporary = File.tempfile(dir: Default::Temporary)

        begin
            expected = copy(name: name, writer: temporary)
            file = File.open(filename: File.join(Default::Descriptors, temporary.fd.to_s))

            temporary.close

            evidence = Linux::FsVerity.enable(file: file)

            Linux::FsVerity.verify(file: file, expectedDigest: evidence.digest)
            file.chmod(0o500)
            checked(file: file, expected: expected)

            ISM::Log.event(kind: Default::Event, status: "fs-verity", detail: name)
            file
        ensure
            temporary.close
            File.delete(temporary.path)
        end
    rescue failure
        file.try(&.close)
        ISM::Error.propagate(failure)
    end

    private def self.prepare(name)
        fd = LibC.createCommandFile(name: name, flags: Default::ExecutableMemory)

        if fd.negative? && Errno.value == Errno::EINVAL
            fd = LibC.createCommandFile(name: name, flags: Default::LegacyMemory)
        end

        if fd.negative?
            error = Errno.value

            restricted = error == Errno::EACCES && File.file?(Default::MemoryPolicy) && File.read(filename: Default::MemoryPolicy).strip == "2"

            if restricted || error.in?(Errno::ENOSYS, Errno::EOPNOTSUPP)
                return filesystem(name: name)
            end

            raise IO::Error.from_os_error(message: Default::Invalid, os_error: error)
        end

        writer = IO::FileDescriptor.new(fd: fd)

        begin
            expected = copy(name: name, writer: writer)

            if LibC.fchmod(fd, 0o500_u32) != 0 || LibC.fcntl(fd, Default::AddSeals, Default::Seals) != 0 ||
               LibC.fcntl(fd, Default::GetSeals, 0) != Default::Seals
                raise IO::Error.new(Default::Invalid)
            end

            file = checked(file: File.open(filename: File.join(Default::Descriptors, fd.to_s)), expected: expected)

            ISM::Log.event(kind: Default::Event, status: "sealed-memory", detail: name)
            file
        ensure
            writer.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Keep only protected descriptors. Every launch gets a fresh offset and close-on-exec state.
    def self.open(name : String)
        @@lock.synchronize do
            key = {LibC.geteuid, name}
            file = @@files[key] ||= prepare(name: name)

            File.open(filename: File.join(Default::Descriptors, file.fd.to_s))
        end
    rescue failure : File::Error
        raise IO::Error.new(Default::Invalid, cause: failure)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.withProgram(name : String, &)
        file = open(name: name)

        begin
            yield File.join(Default::Descriptors, file.fd.to_s)
        ensure
            file.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
