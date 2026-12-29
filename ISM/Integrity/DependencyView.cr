module ISM::Integrity

    # Only traverse real directories inside the manager's private cache.
    private def self.cacheMount(path)
        result = LibC.mountInformation(Core::Linux::Mount::Default::CurrentDirectory, path, LibC::AT_SYMLINK_NOFOLLOW,
            Default::MountId, out info)

        unless result.zero? && (info.mask & Default::MountId) != 0
            raise IO::Error.new(Default::Unsafe % path)
        end

        info.mountId
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.selectionPaths(tree : String, paths = Array(String).new, mount = cacheMount(path: File.dirname(tree)))
        info = File.info(path: tree, follow_symlinks: false)

        unless cacheMount(path: tree) == mount && info.owner_id == "0" && (info.directory? || info.file? || info.symlink?)
            raise IO::Error.new(Default::Unsafe % tree)
        end

        paths << tree

        if info.directory?
            Dir.children(tree).sort.each do |name|
                selectionPaths(tree: File.join(tree, name), paths: paths, mount: mount)
            end
        end

        paths
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.fileInventory(tree, key, seal, scan)
        protectedDirectory(path: tree)

        digest = Digest::SHA512.new
        links = Hash(UInt64, Int64).new
        buffer = Bytes.new(Default::ImageScanBuffer)

        selectionPaths(tree: tree).reverse_each do |path|
            info = File.info(path: path, follow_symlinks: false)
            identity = stamp(path: path)
            evidence = String.new

            if info.symlink?
                evidence = File.readlink(path)
            else
                File.open(filename: path) do |file|
                    unless file.info.same_file?(info)
                        raise IO::Error.new(Default::Changed % path)
                    end

                    if seal
                        Core::Linux::Immutable.change(file: file, enabled: true)
                    end

                    unless Core::Linux::Immutable.enabled?(file: file)
                        raise IO::Error.new(Default::Changed % path)
                    end

                    if info.file?
                        inode = identity[1].to_u64
                        links[inode] = links.fetch(inode, identity[5].to_i64) - 1
                        evidence = Core::Linux::FsVerity.measure(file: file)

                        if scan
                            remaining = info.size

                            while remaining > 0
                                count = file.read(buffer)

                                if count.zero?
                                    raise IO::Error.new(Default::Changed % path)
                                end

                                remaining -= count
                            end
                        end
                    end
                end
            end

            row = {path.lchop(tree), info.type.to_s, info.permissions.value, info.owner_id, info.group_id,
                   identity[1], identity[2], identity[5], attributes(path: path, logical: path), evidence}

            digest.update(row.to_json)
        end

        unless links.values.all?(&.zero?)
            raise IO::Error.new(Default::Unsafe % tree)
        end

        {Default::FilesVersion, key, digest.hexfinal}.to_json
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verifySelection(directory, key, signer, scan)
        protectedDirectory(path: directory)

        if cacheMount(path: directory) != cacheMount(path: File.dirname(directory))
            raise IO::Error.new(Default::Unsafe % directory)
        end

        body = read(path: File.join(directory, Default::FilesManifest))
        signature = read(path: File.join(directory, Default::FilesSignature))
        publicKey = read(path: File.join(signer, Default::Public))
        tree = File.join(directory, Default::ImageSource)

        unless Signing.valid?(publicKey: publicKey.hexbytes, message: body, signature: signature) &&
               body == fileInventory(tree: tree, key: key, seal: false, scan: scan)
            raise IO::Error.new(Default::Untrusted % directory)
        end

        tree
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.prepareFiles(session, cache, sets)
        key = Default::FilesPrefix + Digest::SHA256.hexdigest({Default::FilesVersion, sets.map(&.[0])}.to_json)
        directory = File.join(cache, key)
        signer = protectedDirectory(path: File.join(cache, Default::ImageIdentity))
        view = File.join(session.workspace, Default::ImageView)

        unless File.info?(path: directory, follow_symlinks: false)
            entries = sets.flat_map(&.[1])
            reserve = entries.sum(0_i64) do |entry|
                size = entry.kind == File::Type::File.to_s ? File.size(File.join(root, entry.path.lchop('/'))) : 0_i64

                size + Default::ImageBlock + DependencyIntegrity.treeSize(bytes: size)
            end

            pruneDependencyCache(session: session, cache: cache, reserve: reserve)

            temporary = File.join(cache, Default::ImageWork + key)
            tree = File.join(temporary, Default::ImageSource)

            Dir.mkdir(path: temporary, mode: 0o700)
            Dir.mkdir(path: tree)
            materialise(tree: tree, entries: entries, seal: true)

            body = fileInventory(tree: tree, key: key, seal: true, scan: true)

            atomic(path: File.join(temporary, Default::FilesManifest), data: body)
            atomic(path: File.join(temporary, Default::FilesSignature), data: Signing.sign(seed: seed(directory: signer), message: body))
            syncDirectory(directory: temporary)
            File.rename(old_filename: temporary, new_filename: directory)
            syncDirectory(directory: cache)
        end

        source = protectedDirectory(path: File.join(directory, Default::ImageSource))

        Dir.mkdir_p(path: view)
        File.open(filename: source) do |file|
            pinned = File.join(Default::Descriptors, file.fd.to_s)

            verifySelection(directory: directory, key: key, signer: signer, scan: session.preverify)

            unless file.info.same_file?(File.info(path: source, follow_symlinks: false))
                raise IO::Error.new(Default::Changed % source)
            end

            Core::Linux::Mount.bind(source: pinned, path: view, image: false)

            session.view = view

            unless file.info.same_file?(File.info(path: view))
                raise IO::Error.new(Default::Changed % view)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
