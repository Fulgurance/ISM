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

            if reset && Dir.children(cache).any? { |name| filesEntry(name: name) || fuseEntry(name: name) }
                raise IO::Error.new(Default::Untrusted % signer)
            end

            Dir.each_child(cache) do |name|
                if filesEntry(name: name.lchop(Default::ImageWork))
                    if name.starts_with?(Default::ImageWork)
                        discardSelection(directory: File.join(cache, name))
                    end
                elsif name.starts_with?(Default::ImageWork) || (reset && (imageEntry(name: name) || name == Default::ImageIdentity))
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

    private def self.pruneDependencyCache(session, cache, reserve = 0_i64)
        capacity = Core::Linux::Filesystem.capacity(path: cache)
        total = capacity.total
        free = capacity.available
        minimum = total // 100 * Default::ImageFreePercent
        limit = total // 100 * Default::ImageMaxPercent
        entries = Dir.children(cache).select { |name| imageEntry(name: name) || fuseEntry(name: name) || filesEntry(name: name) }.map do |name|
            directory = File.join(cache, name)

            if filesEntry(name: name)
                usage = selectionPaths(tree: directory).sum(0_i64) do |path|
                    size = File.info(path: path, follow_symlinks: false).size

                    size + Default::ImageBlock + DependencyIntegrity.treeSize(bytes: size)
                end

                next {directory, usage, File.info(directory).modification_time, Core::Security::Policy::Default::FsFiles}
            end

            data = File.info?(File.join(directory, Default::ImageFile), follow_symlinks: false)
            data ||= File.info?(path: File.join(directory, Default::PreviousImageFile), follow_symlinks: false)
            bytes = data.try(&.size) || 0_i64
            if fuseEntry(name: name)
                bytes += File.size(File.join(directory, Default::ImageManifest))
                next {directory, bytes, File.info(directory).modification_time, Core::Security::Policy::Default::Fuse}
            end

            fs = name.starts_with?(Default::FsImagePrefix)
            usage = fs ? bytes + DependencyIntegrity.treeSize(bytes: bytes) : bytes

            {directory, usage, File.info(directory).modification_time, fs ? Core::Security::Policy::Default::FsImage : Core::Security::Policy::Default::Verity}
        end

        used = entries.sum(0_i64) { |item| item[1] }

        entries.sort_by { |item| {item[3] == session.implementation ? 1 : 0, item[2]} }.each do |directory, size, _, _|
            if used + reserve <= limit && free - reserve >= minimum
                break
            end

            unless session.layers.has_key?(directory)
                if filesEntry(name: File.basename(directory))
                    retired = File.join(cache, Default::ImageWork + File.basename(directory))

                    File.rename(old_filename: directory, new_filename: retired)
                    syncDirectory(directory: cache)
                    discardSelection(directory: retired)
                else
                    FileUtils.rm_r(path: directory)
                end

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

    private def self.filesEntry(name)
        name.starts_with?(Default::FilesPrefix) && Default::ImageName.matches?(name.lchop(Default::FilesPrefix))
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.discardSelection(directory)
        protectedDirectory(path: directory)

        paths = selectionPaths(tree: directory)
        links = Hash(UInt64, Int64).new

        paths.each do |path|
            if File.info(path: path, follow_symlinks: false).file?
                identity = stamp(path: path)
                inode = identity[1].to_u64
                links[inode] = links.fetch(inode, identity[5].to_i64) - 1
            end
        end

        unless links.values.all?(&.zero?)
            raise IO::Error.new(Default::Unsafe % directory)
        end

        paths.each do |path|
            unless File.info(path: path, follow_symlinks: false).symlink?
                File.open(filename: path) do |file|
                    Core::Linux::Immutable.change(file: file, enabled: false)
                end
            end
        end

        FileUtils.rm_r(path: directory)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
