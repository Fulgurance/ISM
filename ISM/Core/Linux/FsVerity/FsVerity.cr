module ISM::Core::Linux::FsVerity

    record Evidence, digest : String, salt : String

    class Unsupported < IO::Error
    end

    # Only seal newly prepared private files. Callers must close every writer first.
    def self.enable(file : IO::FileDescriptor) : Evidence
        if LibC.fstat(fd: file.fd, buf: out info).negative?
            raise IO::Error.from_errno(Default::EnableFailure)
        end

        unless info.st_mode & LibC::S_IFMT == LibC::S_IFREG && info.st_nlink == 1 &&
               info.st_uid == LibC.geteuid && (info.st_mode & 0o022).zero?
            raise IO::Error.new(Default::Unsafe)
        end

        salt = Random::Secure.random_bytes(Linux::Default::VeritySaltBytes)
        request = LibC::FsVerityEnable.new(version: Default::Version, algorithm: Default::Sha512,
            blockSize: Linux::Default::VerityBlock.to_u32, saltSize: salt.size.to_u32, saltPointer: salt.to_unsafe.address)

        if LibC.deviceControl(fd: file.fd, request: Default::Enable, argument: pointerof(request)).negative?
            error = Errno.value

            case error
            when Errno::ENOTTY, Errno::EOPNOTSUPP, Default::NoAlgorithm
                raise Unsupported.new("#{Default::EnableFailure}: #{error}")
            when Errno::EINVAL
                # A small filesystem block cannot hold the configured verity block.
                if LibC.openVolume(fd: file.fd, info: out volume).zero? &&
                   volume.blockSize > 0 && volume.blockSize < Linux::Default::VerityBlock
                    raise Unsupported.new("#{Default::EnableFailure}: #{error}")
                end
            end

            raise IO::Error.from_os_error(message: Default::EnableFailure, os_error: error)
        end

        Evidence.new(digest: measure(file: file), salt: salt.hexstring)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # A failed measurement of an expected protected file is never a capability result.
    def self.compilerProof(file : IO::FileDescriptor) : String?
        result = LibC::FsVerityDigest.new(size: Linux::Default::VerityDigestBytes.to_u16)

        if LibC.deviceControl(fd: file.fd, request: Default::Measure, argument: pointerof(result)).negative?
            error = Errno.value

            if error.in?(Errno::ENODATA, Errno::ENOTTY, Errno::EOPNOTSUPP, Errno::ENOSYS)
                return nil
            end

            raise IO::Error.from_os_error(message: Default::MeasureFailure, os_error: error)
        end

        if result.algorithm == Default::Sha512 && result.size == Linux::Default::VerityDigestBytes
            return result.digest.to_slice.hexstring
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.measure(file : IO::FileDescriptor) : String
        result = LibC::FsVerityDigest.new(size: Linux::Default::VerityDigestBytes.to_u16)

        if LibC.deviceControl(fd: file.fd, request: Default::Measure, argument: pointerof(result)).negative?
            if Errno.value == Errno::ENODATA
                raise IO::Error.new(Default::Lost)
            end

            raise IO::Error.from_errno(Default::MeasureFailure)
        end

        unless result.algorithm == Default::Sha512 && result.size == Linux::Default::VerityDigestBytes
            raise IO::Error.new(Default::Mismatch)
        end

        result.digest.to_slice.hexstring
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.verify(file : IO::FileDescriptor, expectedDigest : String)
        unless measure(file: file) == expectedDigest
            raise IO::Error.new(Default::Mismatch)
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.testFile(parent, name, file, contents)
        evidence = enable(file: file)

        verify(file: file, expectedDigest: evidence.digest)

        if file.gets_to_end != contents
            raise IO::Error.new(Default::Mismatch)
        end

        writer = LibC.openat(parent.fd, name, Default::ProbeFlags | LibC::O_WRONLY)

        if writer >= 0
            LibC.close(writer)
            raise IO::Error.new(Default::Writable)
        end

        unless Errno.value == Errno::EPERM || Errno.value == Errno::ETXTBSY
            raise IO::Error.from_errno(Default::Writable)
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.supported?(directory : String) : Bool
        Filesystem.withOwnedDirectory(path: directory) do |parent|
            name = Default::ProbePrefix + Random::Secure.hex(Default::ProbeBytes)
            contents = Random::Secure.hex(Default::ProbeBytes)
            flags = Default::ProbeFlags | LibC::O_CREAT | LibC::O_EXCL | LibC::O_WRONLY
            fd = LibC.openat(parent.fd, name, flags, Default::ProbeMode)

            if fd.negative?
                raise IO::Error.from_errno(Default::ProbeFailure % directory)
            end

            begin
                writer = IO::FileDescriptor.new(fd: fd)

                begin
                    writer.print(contents)
                    writer.flush

                    original = writer.info
                ensure
                    writer.close
                end

                reader = LibC.openat(parent.fd, name, Default::ProbeFlags | LibC::O_RDONLY)

                if reader.negative?
                    raise IO::Error.from_errno(Default::ProbeFailure % directory)
                end

                file = IO::FileDescriptor.new(fd: reader)

                begin
                    unless file.info.same_file?(original)
                        raise IO::Error.new(Default::ProbeFailure % directory)
                    end

                    testFile(parent: parent, name: name, file: file, contents: contents)
                ensure
                    file.close
                end
            ensure
                if LibC.unlinkat(directory: parent.fd, path: name, flags: 0).negative?
                    raise IO::Error.from_errno(Default::ProbeFailure % directory)
                end
            end
        end
    rescue Unsupported
        false
    rescue failure
        ISM::Error.propagate(failure)
    end
end
