module ISM::Integrity

    private def self.cacheDirectory(session)
        cache = protectedDirectory(path: File.join(vault, Default::ImageCache), create: true)

        unless session.locks.has_key?(cache)
            lock = File.open(filename: File.join(cache, Default::ImageLock), mode: "a")

            begin
                lock.flock_exclusive(blocking: false)
            rescue error
                lock.close
                raise error
            end

            session.locks[cache] = lock
            signer = File.join(cache, Default::ImageIdentity)
            reset = !File.exists?(File.join(signer, Default::Key)) || !File.exists?(File.join(signer, Default::Public))

            Dir.each_child(cache) do |name|
                if name.starts_with?(Default::ImageWork) || (reset && (imageEntry(name: name) || name == Default::ImageIdentity))
                    FileUtils.rm_r(path: File.join(cache, name))
                end
            end

            if reset
                createIdentity(directory: signer)
            end

            protectedDirectory(path: signer)
        end

        cache
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.pruneImages(session, cache, reserve = 0_i64)
        capacity = Core::Linux::Filesystem.capacity(path: cache)
        total = capacity.total
        free = capacity.available
        minimum = total // 100 * Default::ImageFreePercent
        limit = total // 100 * Default::ImageMaxPercent
        images = Dir.children(cache).select { |name| imageEntry(name: name) }.map do |name|
            directory = File.join(cache, name)
            data = File.info?(File.join(directory, Default::ImageFile), follow_symlinks: false)
            bytes = data.try(&.size) || 0_i64
            fs = name.starts_with?(Default::FsImagePrefix)
            usage = fs ? bytes + DependencyIntegrity.treeSize(bytes: bytes) : bytes

            {directory, usage, File.info(directory).modification_time, fs}
        end

        used = images.sum(0_i64) { |item| item[1] }
        activeFs = session.implementation == Core::Security::Policy::Default::FsImage

        images.sort_by { |item| {item[3] == activeFs ? 1 : 0, item[2]} }.each do |directory, size, _, _|
            if used + reserve <= limit && free - reserve >= minimum
                break
            end

            unless session.layers.has_key?(directory)
                FileUtils.rm_r(path: directory)
                used -= size
                free = Core::Linux::Filesystem.capacity(path: cache).available
            end
        end

        if free - reserve < minimum
            raise IO::Error.new(Default::ImageSpace % {cache, reserve + minimum, free, reserve + minimum - free})
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.formatImage(data, key, size, method)
        length, hash, salt = DependencyIntegrity.prepare(method: method, data: data, size: size) do |arguments|
            imageCommand(tool: Default::Verity, arguments: arguments)
        end

        Default::ImageFields % {key, length, size, hash, salt, method}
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

        pruneImages(session: session, cache: cache, reserve: bytes + DependencyIntegrity.treeSize(bytes: bytes))
        imageCommand(tool: Default::ImageBuilder, arguments: Default::ImageFormat + [data, tree])
        FileUtils.rm_r(path: tree)

        size = File.size(data)

        unless size > 0 && size.divisible_by?(Default::ImageBlock)
            raise IO::Error.new(Default::Invalid % data)
        end

        pruneImages(session: session, cache: cache, reserve: DependencyIntegrity.treeSize(bytes: size))

        body = formatImage(data: data, key: key, size: size, method: session.implementation)

        File.open(filename: data) { |file| file.fsync }
        atomic(path: File.join(temp, Default::ImageManifest), data: body)
        atomic(path: File.join(temp, Default::ImageSignature), data: Signing.sign(seed: seed(directory: signer), message: body))
        syncDirectory(directory: temp)

        # Publish only after authenticating and mounting the exact prepared file.
        layer = mapImage(session: session, cache: cache, key: key, preparing: true)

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
        method = session.implementation
        fs = method == Core::Security::Policy::Default::FsImage

        unless fields.size == 16 && imageEntry(name: key) && key.starts_with?(Default::FsImagePrefix) == fs
            raise IO::Error.new(Default::Invalid % directory)
        end

        size = fields[3].to_i64
        offset = fields[5].to_i64
        hash = fields[7]
        salt = fields[9]

        unless offset > 0 && offset.divisible_by?(Default::ImageBlock) && size == (fs ? offset : offset + DependencyIntegrity.treeSize(bytes: offset)) &&
               Default::ImageRoot.matches?(hash) && Default::ImageSalt.matches?(salt) &&
               body == Default::ImageFields % {key, size, offset, hash, salt, method}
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
