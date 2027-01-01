module ISM::Integrity

    # One signed record per release. Keep it apart from package generation heads.
    record KernelRecord, format : String, owner : String, release : String, generation : String,
        image : String, configuration : String, systemMap : String, modules : String do
        include JSON::Serializable
    end

    private def self.kernelPath(directory, release)
        File.join(directory, Default::KernelRecords, Digest::SHA256.hexdigest(release))
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.writeKernel(directory, signer, record)
        folder = File.join(directory, Default::KernelRecords)

        protectedDirectory(path: folder, create: true)

        body = record.to_json
        signature = Signing.sign(seed: seed(directory: signer), message: body)

        atomic(path: kernelPath(directory: directory, release: record.release), data: signature + body)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.readKernel(directory, path)
        protectedDirectory(path: File.dirname(path))

        data = read(path: path)
        width = Default::SignatureBytes * 2
        signature = data.byte_slice(0, width)
        body = data.byte_slice(width)
        valid = [directory, signingDirectory(directory: directory)].uniq.any? do |signer|
            key = read(path: File.join(signer, Default::Public))

            Signing.valid?(publicKey: key.hexbytes, message: body, signature: signature)
        end

        unless valid
            raise IO::Error.new(Default::Untrusted % path)
        end

        record = KernelRecord.from_json(body)

        unless record.format == Default::KernelFormat && kernelPath(directory: directory, release: record.release) == path
            raise IO::Error.new(Default::Untrusted % path)
        end

        record
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.transferKernels(directory, incoming)
        folder = File.join(directory, Default::KernelRecords)

        if File.info?(folder, follow_symlinks: false)
            protectedDirectory(path: folder)

            Dir.each_child(folder) do |name|
                unless name.starts_with?(Default::Temporary)
                    record = readKernel(directory: directory, path: File.join(folder, name))

                    writeKernel(directory: incoming, signer: incoming, record: record)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.kernelRecord(release : String, owner : String)
        Core::Security.runAsSuperUser(propagate: true) do
            directory = vault
            path = kernelPath(directory: directory, release: release)

            unless File.info?(path, follow_symlinks: false)
                raise IO::Error.new(Default::KernelMissing % release)
            end

            record = readKernel(directory: directory, path: path)

            unless record.owner == owner && record.release == release
                raise IO::Error.new(Default::KernelFailure % release)
            end

            record
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.kernelFile(path, limit = Core::KernelReader::Default::ImageLimit, minimum = 1, &)
        flags = LibC::O_RDONLY | LibC::O_CLOEXEC | LibC::O_NOFOLLOW | LibC::O_NONBLOCK
        fd = LibC.open(path, flags)

        if fd < 0
            raise IO::Error.new(Default::Unsafe % path)
        end

        input = IO::FileDescriptor.new(fd: fd)

        begin
            info = input.info

            unless info.file? && info.size.in?(minimum..limit)
                raise IO::Error.new(Default::Unsafe % path)
            end

            yield input
        ensure
            input.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.kernelDigest(path, minimum = 1)
        kernelFile(path: path, minimum: minimum) { |input| Digest::SHA512.new.update(input).hexfinal }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.kernelModules(path)
        unless File.info?(path, follow_symlinks: false)
            return Default::Missing
        end

        unless File.info(path, follow_symlinks: false).directory? && File.realpath(path).starts_with?(root.chomp('/') + "/")
            raise IO::Error.new(Default::Unsafe % path)
        end

        # Keep root ownership visible consistently inside the read-only worker namespace.
        Core::Security.runAsSuperUser(propagate: true) do
            Core::Worker.inventory(path: path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.publishKernel(owner, release, image, config, map, modules)
        record = KernelRecord.new(format: Default::KernelFormat, owner: owner, release: release,
                                  generation: Random::Secure.hex(32), image: image, configuration: config,
                                  systemMap: map, modules: kernelModules(path: modules))

        Core::Security.runAsSuperUser(propagate: true) do
            directory = vault(create: true)

            writeKernel(directory: directory, signer: signingDirectory(directory: directory), record: record)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
