module ISM::Core::TaskProgram

    @@files = {} of Tuple(UInt32, String) => File
    @@locks : Hash(String, Mutex) = Default::Sources.keys.to_h { |name| {name, Mutex.new} }

    def self.manifest
        Default::Fingerprint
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

    private def self.filesystem(name, input, expected)
        temporary = File.tempfile(dir: Default::Temporary)

        begin
            IO.copy(input, temporary)
            temporary.flush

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

    def self.protect(name, input, expected)
        fd = LibC.createCommandFile(name: name, flags: Default::ExecutableMemory)

        if fd.negative? && Errno.value == Errno::EINVAL
            fd = LibC.createCommandFile(name: name, flags: Default::LegacyMemory)
        end

        if fd.negative?
            error = Errno.value

            restricted = error == Errno::EACCES && File.file?(Default::MemoryPolicy) && File.read(filename: Default::MemoryPolicy).strip == "2"

            if restricted || error.in?(Errno::ENOSYS, Errno::EOPNOTSUPP)
                return filesystem(name: name, input: input, expected: expected)
            end

            raise IO::Error.from_os_error(message: Default::Invalid, os_error: error)
        end

        writer = IO::FileDescriptor.new(fd: fd)

        begin
            IO.copy(input, writer)
            writer.flush

            if LibC.fchmod(fd, 0o500_u32) != 0 || LibC.fcntl(fd, Default::AddSeals, Default::Seals) != 0 ||
               LibC.fcntl(fd, Default::GetSeals, 0) != Default::Seals
                raise IO::Error.new(Default::Invalid)
            end

            file = checked(file: File.open(filename: File.join(Default::Descriptors, fd.to_s)), expected: expected)

            ISM::Log.event(kind: Default::Event, status: "sealed-memory", detail: name)
            file
        rescue failure
            file.try(&.close)
            ISM::Error.propagate(failure)
        ensure
            writer.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Load the validator before taking the cross-process publication lock.
    private def self.prepare(name) : File
        validator = name == Default::Validator ? nil : open(name: Default::Validator)
        program, digest = acquire(name: name, validator: validator)
        frozen = protect(name: name, input: program, expected: digest)

        if name == Default::Validator
            Hardening.validate(input: frozen)
        end

        frozen
    rescue failure
        frozen.try(&.close)
        ISM::Error.propagate(failure)
    ensure
        validator.try(&.close)
        program.try(&.close)
    end

    # Keep only protected descriptors. Every launch gets a fresh offset and close-on-exec state.
    def self.open(name : String) : File
        @@locks[name].synchronize do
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
