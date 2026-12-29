module ISM::Integrity

    private def self.formatImage(data, key, size, method, format)
        length, hash, salt = DependencyIntegrity.prepare(method: method, data: data, size: size) do |arguments|
            imageCommand(tool: Default::Verity, arguments: arguments)
        end

        Default::ImageFields % {key, length, size, hash, salt, method, format}
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.imageEntry(name)
        Default::ImageName.matches?(name.lchop(Default::FsImagePrefix))
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.createImage(session, cache, key, entries)
        temp = File.join(cache, Default::ImageWork + key)
        tree = File.join(temp, Default::ImageSource)
        data = File.join(temp, Default::ImageFile)
        signer = File.join(cache, Default::ImageIdentity)

        Dir.mkdir(path: temp, mode: 0o700)
        Dir.mkdir(path: tree)
        materialise(tree: tree, entries: entries)

        # Reserve space for a raw-sized image plus its tree before compression.
        bytes = entries.sum(0_i64) do |entry|
            if entry.kind == File::Type::File.to_s && (entry.hardLink.empty? || entry.hardLink == entry.path)
                File.size(File.join(tree, entry.path.lchop('/')))
            else
                0_i64
            end
        end

        pruneDependencyCache(session: session, cache: cache, reserve: bytes + DependencyIntegrity.treeSize(bytes: bytes))

        arguments = session.format == Core::Security::Policy::Default::Squash ? [tree, data] + Default::SquashArguments : Default::ErofsArguments + [data, tree]

        imageCommand(tool: DependencyIntegrity.builder(format: session.format), arguments: arguments)
        FileUtils.rm_r(path: tree)

        size = File.size(data)

        unless size > 0 && size.divisible_by?(Default::ImageBlock)
            raise IO::Error.new(Default::Invalid % data)
        end

        pruneDependencyCache(session: session, cache: cache, reserve: DependencyIntegrity.treeSize(bytes: size))

        body = formatImage(data: data, key: key, size: size, method: session.implementation, format: session.format)

        File.open(filename: data) { |file| file.fsync }
        atomic(path: File.join(temp, Default::ImageManifest), data: body)
        atomic(path: File.join(temp, Default::ImageSignature), data: Signing.sign(seed: seed(directory: signer), message: body))
        syncDirectory(directory: temp)

        # Publish only after authenticating and mounting the exact prepared file.
        layer = mapImage(session: session, cache: cache, key: key, preparing: true)

        verifyProjection(tree: File.join(session.workspace, layer), entries: entries)
        File.rename(old_filename: temp, new_filename: File.join(cache, key))
        syncDirectory(directory: cache)

        layer
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if temp && Dir.exists?(temp)
            FileUtils.rm_r(path: temp)
        end
    end

    private def self.withVerifiedImage(session, cache, key, previous, preparing, &)
        directory = protectedDirectory(path: File.join(cache, preparing ? Default::ImageWork + key : key))
        data = File.join(directory, Default::ImageFile)
        body = read(path: File.join(directory, Default::ImageManifest))
        signature = read(path: File.join(directory, Default::ImageSignature))
        publicKey = read(path: File.join(cache, Default::ImageIdentity, Default::Public))

        if previous && previous.manifest != body
            raise IO::Error.new(Default::Untrusted % directory)
        end

        unless Signing.valid?(publicKey: publicKey.hexbytes, message: body, signature: signature)
            raise IO::Error.new(Default::Untrusted % directory)
        end

        fields = body.lines.map(&.strip)
        format = session.format
        method = session.implementation
        fs = method == Core::Security::Policy::Default::FsImage

        unless fields.size == 18 && imageEntry(name: key) && key.starts_with?(Default::FsImagePrefix) == fs
            raise IO::Error.new(Default::Invalid % directory)
        end

        size = fields[3].to_i64
        offset = fields[5].to_i64
        hash = fields[7]
        salt = fields[9]

        unless offset > 0 && offset.divisible_by?(Default::ImageBlock) && size == (fs ? offset : offset + DependencyIntegrity.treeSize(bytes: offset)) &&
               Default::ImageRoot.matches?(hash) && Default::ImageSalt.matches?(salt) &&
               body == Default::ImageFields % {key, size, offset, hash, salt, method, format}
            raise IO::Error.new(Default::Invalid % directory)
        end

        Core::Linux::LoopDevice.withImage(path: data, size: size) do |image|
            if LibC.fstat(fd: image.fd, buf: out info).negative? || info.st_nlink != 1
                raise IO::Error.new(Default::Unsafe % data)
            end

            if session.attachment == Core::Security::Policy::Default::Direct
                unless fs
                    raise IO::Error.new(Default::Invalid % data)
                end

                DependencyIntegrity::FsVerityImage.verify(image: image, size: offset, hash: hash, preverify: session.preverify)
                File.touch(filename: directory)

                next yield image, nil, body, offset // Default::ImageBlock, hash, salt
            elsif session.attachment != Core::Security::Policy::Default::Loop
                raise IO::Error.new(Default::Invalid % data)
            end

            Core::Linux::LoopDevice.withDevice(image: image, size: size, existing: previous.try(&.number)) do |path, number, device|
                DependencyIntegrity.verify(method: method, image: image, path: path, offset: offset, hash: hash,
                    salt: salt, preverify: session.preverify) do |arguments|
                    imageCommand(tool: Default::Verity, arguments: arguments)
                end

                File.touch(filename: directory)

                yield fs ? path : device, number, body, offset // Default::ImageBlock, hash, salt
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
