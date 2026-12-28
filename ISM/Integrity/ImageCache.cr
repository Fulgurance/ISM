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
                if name.starts_with?(Default::ImageWork) || (reset && (Default::ImageName.matches?(name) || name == Default::ImageIdentity))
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
        images = Dir.children(cache).select { |name| Default::ImageName.matches?(name) }.map do |name|
            directory = File.join(cache, name)
            data = File.info?(File.join(directory, Default::ImageFile), follow_symlinks: false)

            {directory, data.try(&.size) || 0_i64, File.info(directory).modification_time}
        end

        used = images.sum(0_i64) { |item| item[1] }

        images.sort_by(&.[2]).each do |directory, size, _|
            if used + reserve <= limit && free - reserve >= minimum
                break
            end

            unless session.layers.has_key?(directory)
                FileUtils.rm_r(path: directory)
                used -= size
                free += size
            end
        end

        if free - reserve < minimum
            raise IO::Error.new(Default::ImageSpace % {cache, reserve + minimum, free, reserve + minimum - free})
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Count the superblock and every level of the dm-verity hash tree.
    private def self.treeSize(bytes : Int64)
        blocks = (bytes + Default::ImageBlock - 1) // Default::ImageBlock
        total = 1_i64

        while blocks > 1
            blocks = (blocks + Default::ImageFanout - 1) // Default::ImageFanout
            total += blocks
        end

        total * Default::ImageBlock
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.formatImage(data, key, size)
        salt = Random::Secure.hex(Default::ImageSaltBytes)
        arguments = ["format"] + Default::ImageParameters + ["--salt=#{salt}", "--hash-offset=#{size}", data, data]
        report = imageCommand(tool: Default::Verity, arguments: arguments)
        hash = report.match(Default::ReportRoot).try(&.[1])
        reportedSalt = report.match(Default::ReportSalt).try(&.[1])
        length = File.size(data)

        unless hash && Default::ImageRoot.matches?(hash) && reportedSalt == salt && length == size + treeSize(bytes: size)
            raise IO::Error.new(Default::Invalid % data)
        end

        Default::ImageFields % {key, length, size, hash, salt}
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

        pruneImages(session: session, cache: cache, reserve: bytes + treeSize(bytes: bytes))
        imageCommand(tool: Default::ImageBuilder, arguments: Default::ImageFormat + [data, tree])
        FileUtils.rm_r(path: tree)

        size = File.size(data)

        unless size > 0 && size.divisible_by?(Default::ImageBlock)
            raise IO::Error.new(Default::Invalid % data)
        end

        pruneImages(session: session, cache: cache, reserve: treeSize(bytes: size))

        body = formatImage(data: data, key: key, size: size)

        File.open(filename: data) { |file| file.fsync }
        atomic(path: File.join(temp, Default::ImageManifest), data: body)
        atomic(path: File.join(temp, Default::ImageSignature), data: Signing.sign(seed: seed(directory: signer), message: body))
        File.rename(old_filename: temp, new_filename: File.join(cache, key))
        syncDirectory(directory: cache)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if temp && Dir.exists?(temp)
            FileUtils.rm_r(path: temp)
        end
    end

    private def self.withVerifiedImage(cache, key, previous, &)
        directory = protectedDirectory(path: File.join(cache, key))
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
        unless fields.size == 14 && Default::ImageName.matches?(key)
            raise IO::Error.new(Default::Invalid % directory)
        end

        size = fields[3].to_i64
        offset = fields[5].to_i64
        hash = fields[7]
        salt = fields[9]

        unless offset > 0 && offset.divisible_by?(Default::ImageBlock) && size == offset + treeSize(bytes: offset) &&
               Default::ImageRoot.matches?(hash) && Default::ImageSalt.matches?(salt) &&
               body == Default::ImageFields % {key, size, offset, hash, salt}
            raise IO::Error.new(Default::Invalid % directory)
        end

        Core::Linux::LoopDevice.withImage(path: data, size: size) do |image|
            Core::Linux::LoopDevice.withDevice(image: image, size: size, existing: previous.try(&.number)) do |path, number, device|
                # Use the authenticated parameters and skip the on-disk superblock, just like the kernel table.
                arguments = ["verify", "--no-superblock"] + Default::ImageParameters + ["--salt=#{salt}",
                    "--data-blocks=#{offset // Default::ImageBlock}", "--hash-offset=#{offset + Default::ImageBlock}", path, path, hash]

                imageCommand(tool: Default::Verity, arguments: arguments)
                File.touch(filename: directory)

                yield device, number, body, offset // Default::ImageBlock, hash, salt
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
