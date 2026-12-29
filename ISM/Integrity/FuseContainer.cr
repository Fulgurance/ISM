module ISM::Integrity

    alias Fuse = Core::Linux::Fuse
    alias FD = Core::Linux::Fuse::Default

    private def self.fuseEntry(name)
        name.starts_with?(FD::Prefix) && Default::ImageName.matches?(name.lchop(FD::Prefix))
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.fuseNodes(entries, data)
        paths = Hash(String, Fuse::Node).new
        directories = [FD::Root] + Default::MountPoints.map { |item| File.join(FD::Root, item) }

        entries.sort_by(&.path).each do |entry|
            name = entry.path
            parent = File.dirname(name)
            link = group = String.new
            offset = data.pos
            size = 0_i64

            until parent == FD::Root
                directories << parent
                parent = File.dirname(parent)
            end

            unless entry.attributes.empty?
                raise IO::Error.new(FD::Attributes)
            end

            mode = projectedMode(entry: entry)

            case entry.kind
            when File::Type::Directory.to_s
                mode |= FD::DirectoryMode
            when File::Type::Symlink.to_s
                link = dependencyLink(entry: entry)
                size = link.bytesize.to_i64
                mode = FD::LinkMode | entry.mode.to_i(8)
            when File::Type::File.to_s
                mode |= FD::FileMode

                if entry.hardLink.empty? || entry.hardLink == name
                    withVerifiedFile(entry: entry) do |input|
                        size = IO.copy(src: input, dst: data)
                    end
                else
                    group = entry.hardLink
                    first = paths[group]
                    size = first[:size]
                    offset = first[:offset]
                end
            else
                raise IO::Error.new(Default::Unsafe % name)
            end

            paths[name] = {path: name, mode: mode, uid: entry.owner.to_u32, gid: entry.group.to_u32, offset: offset, size: size, link: link, group: group}
        end

        directories.uniq.each do |name|
            paths[name] ||= {path: name, mode: FD::DirectoryMode | FD::ReadOnly, uid: 0_u32, gid: 0_u32, offset: 0_i64, size: 0_i64, link: "", group: ""}
        end

        paths.values.sort_by(&.[:path])
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.fuseHashes(file, salt, length)
        output = IO::Memory.new
        bytes = Bytes.new(FD::Block)
        remaining = length

        while remaining > 0
            part = bytes[0, Math.min(remaining, FD::Block.to_i64).to_i]

            file.read_fully(part)
            output.write(Fuse.hash(salt: salt, bytes: part))
            remaining -= part.size
        end

        output.to_slice
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.packFuse(session, cache, key, entries)
        temp = File.join(cache, Default::ImageWork + key)
        signer = File.join(cache, Default::ImageIdentity)
        reserve = entries.sum(0_i64) do |entry|
            if entry.kind == File::Type::File.to_s
                File.size(File.join(root, entry.path.lchop('/'))) + FD::Block
            else
                Default::ImageBlock.to_i64
            end
        end

        pruneDependencyCache(session: session, cache: cache, reserve: reserve + reserve // 1024)
        Dir.mkdir(path: temp, mode: 0o700)

        body = File.open(filename: File.join(temp, Default::ImageFile), mode: "w+", perm: 0o600) do |file|
            nodes = fuseNodes(entries: entries, data: file)
            length = file.pos
            salt = Random::Secure.random_bytes(32)

            file.rewind

            leaves = fuseHashes(file: file, salt: salt, length: length)
            inventory = {key: key, length: length, salt: salt.hexstring, root: Fuse.root(salt: salt, leaves: leaves), nodes: nodes}

            file.seek(length)
            file.write(leaves)
            file.fsync
            inventory.to_json
        end

        if body.bytesize > FD::Limit
            raise IO::Error.new(FD::Failure)
        end

        atomic(path: File.join(temp, Default::ImageManifest), data: body)
        atomic(path: File.join(temp, Default::ImageSignature), data: Signing.sign(seed: seed(directory: signer), message: body))
        syncDirectory(directory: temp)
        temp
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.prepareFuse(session, cache, sets)
        entries = sets.flat_map(&.[1])
        key = FD::Prefix + Digest::SHA256.hexdigest({root, sets.map(&.[0]), entries.map(&.toData), Default::MountPoints, session.preverify}.to_json)
        directory = File.join(cache, key)

        fresh = !File.info?(path: directory, follow_symlinks: false)

        if fresh
            directory = packFuse(session: session, cache: cache, key: key, entries: entries)
        end

        protectedDirectory(path: directory)

        body = read(path: File.join(directory, Default::ImageManifest))
        signature = read(path: File.join(directory, Default::ImageSignature))
        publicKey = read(path: File.join(cache, Default::ImageIdentity, Default::Public))

        unless body.bytesize <= FD::Limit && Signing.valid?(publicKey: publicKey.hexbytes, message: body, signature: signature)
            raise IO::Error.new(Default::Untrusted % directory)
        end

        inventory = Fuse::Inventory.from_json(body)
        length = inventory[:length]
        bytes = ((length + FD::Block - 1) // FD::Block) * 64

        unless inventory[:key] == key && length >= 0 && bytes <= FD::Limit
            raise IO::Error.new(Default::Untrusted % directory)
        end

        path = File.join(directory, Default::ImageFile)
        descriptor = LibC.open(path, LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC)

        if descriptor < 0
            raise IO::Error.new(Default::Unsafe % path)
        end

        data = IO::FileDescriptor.new(fd: descriptor)
        session.container = data
        info = data.info

        unless info.file? && info.size == length + bytes && info.owner_id == "0" && info.permissions.value == 0o600 &&
               LibC.fstat(data.fd, out stat).zero? && stat.st_nlink == 1
            raise IO::Error.new(Default::Unsafe % path)
        end

        salt = inventory[:salt].hexbytes
        leaves = Bytes.new(bytes.to_i)

        data.seek(length)
        data.read_fully(leaves)
        data.rewind

        unless Fuse.root(salt: salt, leaves: leaves) == inventory[:root] &&
               (!session.preverify || fuseHashes(file: data, salt: salt, length: length) == leaves)
            raise IO::Error.new(Default::Changed % path)
        end

        session.fuseBody = body
        session.leaves = leaves
        session.copyEntries = entries
        startFuse(session: session, fresh: fresh)

        if fresh
            File.rename(old_filename: directory, new_filename: File.join(cache, key))
            syncDirectory(directory: cache)
        end
    rescue failure
        if session.view
            releaseView(session: session)
        end

        session.container.try(&.close)
        session.container = nil
        ISM::Error.propagate(failure)
    end
end
