module ISM::Integrity

    # Pin each directory without following links. Only the leaf can be a symlink.
    private def self.withParent(path : String, &)
        flags = Default::RootHandle | LibC::O_CLOEXEC | LibC::O_NOFOLLOW | Default::DirectoryFlag
        fd = LibC.open("/", flags)

        if fd < 0
            raise IO::Error.new(Default::Unsafe % path)
        end

        File.dirname(path).split('/', remove_empty: true).each do |part|
            child = LibC.openat(fd, part, flags)

            if child < 0
                raise File::Error.from_os_error(Default::Unsafe % path, Errno.value, file: path)
            end

            LibC.close(fd)
            fd = child
        end

        pinned = File.join(Default::Descriptors, fd.to_s)

        unless File.realpath(pinned) == File.dirname(path)
            raise IO::Error.new(Default::Unsafe % path)
        end

        yield File.join(pinned, File.basename(path))
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if fd && fd >= 0
            LibC.close(fd)
        end
    end

    private def self.stamp(path : String)
        unless LibC.lstat(path, out stat) == 0
            raise File::Error.from_os_error(Default::Changed % path, Errno.value, file: path)
        end

        {stat.st_dev, stat.st_ino, stat.st_size, stat.st_ctim.tv_sec, stat.st_ctim.tv_nsec, stat.st_nlink}
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Hex names permit binary attribute names without interpreting terminal or INF syntax.
    private def self.attributes(path : String, logical : String)
        size = LibC.llistxattr(path, nil, 0)

        if size == 0 || (size < 0 && Errno.value == Errno::EOPNOTSUPP)
            return String.new
        end

        if size < 0 || size > Default::AttributesLimit
            raise IO::Error.new(Default::AttributeFailure % logical)
        end

        names = Bytes.new(size.to_i)

        unless LibC.llistxattr(path, names, names.size) == size
            raise IO::Error.new(Default::Changed % logical)
        end

        String.new(names).split('\0', remove_empty: true).sort.map do |name|
            length = LibC.readMountAttribute(path, name, nil, 0)

            if length < 0 || length > Default::AttributesLimit
                raise IO::Error.new(Default::AttributeFailure % logical)
            end

            value = Bytes.new(length.to_i)

            unless LibC.readMountAttribute(path, name, value, value.size) == length
                raise IO::Error.new(Default::Changed % logical)
            end

            name.to_slice.hexstring + "=" + Digest::SHA512.hexdigest(value)
        end.join(",")
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Never open a substituted device. Reopen the pinned regular inode through procfs.
    def self.capture(logical : String, path : String, output : IO? = nil, links : Hash(String, String)? = nil, binaries : Array(String)? = nil)
        absolute = File.expand_path(path)

        started = false

        withParent(path: absolute) do |leaf|
            before = stamp(path: leaf)
            started = true
            info = File.info(path: leaf, follow_symlinks: false)
            entry = Entry.new(path: logical)

            entry.describe(info: info)
            entry.attributes = attributes(path: leaf, logical: logical)

            if info.file?
                fd = LibC.open(leaf, Default::RootHandle | LibC::O_NOFOLLOW | LibC::O_CLOEXEC)

                if fd < 0
                    raise IO::Error.new(Default::Changed % logical)
                end

                begin
                    handle = IO::FileDescriptor.new(fd)
                    pinned = File.join(Default::Descriptors, fd.to_s)

                    unless handle.info.same_file?(info) && handle.info.file?
                        raise IO::Error.new(Default::Changed % logical)
                    end

                    digest = Digest::SHA512.new

                    File.open(filename: pinned) do |input|
                        if binaries && Core::LibraryDependencies.headerIdentity(input: input)
                            inspection = Core::Elf::Inspection.verified(input: input, digest: digest)

                            binaries << {path: logical, architecture: inspection[:architecture], method: inspection[:method], security: inspection[:security]}.to_json
                        elsif output
                            buffer = Bytes.new(Default::AttributesLimit)

                            while (count = input.read(buffer)) > 0
                                digest.update(buffer[0, count])
                                output.write(buffer[0, count])
                            end
                        else
                            digest.update(input)
                        end
                    end

                    entry.checksum = Default::Sha + digest.hexfinal
                ensure
                    handle.try(&.close)
                end

                if links && before.last > 1
                    links[logical] = "#{before[0]}:#{before[1]}"
                end
            elsif info.symlink?
                entry.checksum = Default::LinkSha + Digest::SHA512.hexdigest(File.readlink(leaf))
            elsif !info.directory?
                raise IO::Error.new(Default::Unsafe % logical)
            end

            unless before == stamp(path: leaf) && before == stamp(path: absolute) && File.realpath(File.dirname(absolute)) == File.dirname(absolute)
                raise IO::Error.new(Default::Changed % logical)
            end

            entry
        end
    rescue missing : File::NotFoundError
        if started || File.info?(path, follow_symlinks: false)
            raise IO::Error.new(Default::Changed % logical)
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Represent relationships using the first authorised name, never a machine-specific inode.
    private def self.groups(links)
        result = Hash(String, String).new

        links.keys.group_by { |path| links[path] }.each_value do |names|
            if names.size > 1
                first = names.min

                names.each { |name| result[name] = first }
            end
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.stableAttributes(entry)
        entry.attributes.split(',').reject do |field|
            Default::MutableAttributes.any? { |name| field.starts_with?(name.to_slice.hexstring + "=") }
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.transitionAllowed?(entry, actual)
        stableAttributes(entry: entry) == stableAttributes(entry: actual)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.compare(files, targetPath, metadata)
        links = Hash(String, String).new
        changed = Set(String).new

        files.each do |entry|
            actual = observed(targetPath: targetPath, entry: entry, links: links)

            unless matches?(entry: entry, actual: actual, metadata: metadata)
                changed << entry.path
            end
        end

        relationships = groups(links: links)

        files.each do |entry|
            unless entry.hardLink == relationships.fetch(entry.path, String.new)
                changed << entry.path
            end
        end

        changed.to_a
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.object(directory, digest)
        unless digest.matches?(Default::DigestPattern)
            raise IO::Error.new(Default::Invalid % digest)
        end

        folder = protectedDirectory(path: File.join(directory, Default::Objects))
        data = read(path: File.join(folder, digest))

        unless Digest::SHA512.hexdigest(data) == digest
            raise IO::Error.new(Default::Untrusted % digest)
        end

        data
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.retain(directory, data)
        digest = Digest::SHA512.hexdigest(data)
        folder = protectedDirectory(path: File.join(directory, Default::Objects), create: true)
        path = File.join(folder, digest)

        unless File.exists?(path)
            atomic(path: path, data: data)
        end

        object(directory: directory, digest: digest)
        digest
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.original(digest : String)
        Core::Security.runAsSuperUser(propagate: true) do
            object(directory: vault, digest: digest)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.retainDefault(logical : String, path : String)
        output = IO::Memory.new
        entry = capture(logical: logical, path: path, output: output)

        unless entry && entry.checksum == Default::Sha + Digest::SHA512.hexdigest(output.to_slice)
            raise IO::Error.new(Default::Changed % logical)
        end

        Core::Security.runAsSuperUser(propagate: true) do
            Default::Sha + retain(directory: vault(create: true), data: output.to_s)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.mapDigest(software, directory)
        unless software.authenticatedMap.empty?
            return software.authenticatedMap
        end

        data = software.appliedMap

        if !data && File.info?(software.securityMapFilePath, follow_symlinks: false)
            data = read(path: software.securityMapFilePath)
        end

        data ? retain(directory: directory, data: data) : Default::NoMap
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.validateObjects(record, directory)
        if record.securityMap != Default::NoMap
            object(directory: directory, digest: record.securityMap)
        end

        record.files.each do |entry|
            if digest = entry.distributedChecksum
                unless digest.starts_with?(Default::Sha)
                    raise IO::Error.new(Default::Invalid % entry.path)
                end

                object(directory: directory, digest: digest.lchop(Default::Sha))
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
