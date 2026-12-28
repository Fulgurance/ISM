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
        stats = imageCommand(tool: Default::Capacity, arguments: ["-Pk", cache]).lines.last.split
        total = stats[1].to_i64 * 1024
        free = stats[3].to_i64 * 1024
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

        pruneImages(session: session, cache: cache, reserve: bytes + bytes // 64 + Default::ImageBlock)
        imageCommand(tool: Default::ImageBuilder, arguments: Default::ImageFormat + [data, tree])
        FileUtils.rm_r(path: tree)

        size = File.size(data)

        unless size > 0 && size.divisible_by?(Default::ImageBlock)
            raise IO::Error.new(Default::Invalid % data)
        end

        report = imageCommand(tool: Default::Verity, arguments: ["format", "--hash=sha256", "--data-block-size=4096",
            "--hash-block-size=4096", "--hash-offset=#{size}", data, data])
        hash = report.match(Default::ImageHash).try(&.[1])
        salt = report.match(Default::ImageSalt).try(&.[1])

        unless hash && salt
            raise IO::Error.new(Default::Invalid % data)
        end

        body = Default::ImageFields % {key, File.size(data), size, hash, salt}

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

    private def self.verifyImage(cache, key)
        directory = protectedDirectory(path: File.join(cache, key))
        data = File.join(directory, Default::ImageFile)
        body = read(path: File.join(directory, Default::ImageManifest))
        signature = read(path: File.join(directory, Default::ImageSignature))
        publicKey = read(path: File.join(cache, Default::ImageIdentity, Default::Public))
        info = File.info(path: data, follow_symlinks: false)

        unless info.file? && info.owner_id == "0" && info.permissions.value & 0o022 == 0 &&
               Signing.valid?(publicKey: publicKey.hexbytes, message: body, signature: signature)
            raise IO::Error.new(Default::Untrusted % directory)
        end

        fields = body.lines.map(&.strip)
        offset = fields[5].to_i64
        hash = fields[7]
        salt = fields[9]

        unless fields[1] == key && fields[3].to_i64 == info.size && offset > 0 && offset < info.size &&
               offset.divisible_by?(Default::ImageBlock) && Default::ImageName.matches?(hash) && Default::ImageName.matches?(salt)
            raise IO::Error.new(Default::Invalid % directory)
        end

        imageCommand(tool: Default::Verity, arguments: ["verify", "--hash-offset=#{offset}", data, data, hash])
        File.touch(filename: directory)

        {data, offset // Default::ImageBlock, hash, salt}
    rescue failure
        ISM::Error.propagate(failure)
    end
end
