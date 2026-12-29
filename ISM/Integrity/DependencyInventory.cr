module ISM::Integrity

    # Only restore values matching the authenticated attribute digests. Read
    # through a pinned parent and never follow a source or destination link.
    private def self.restoreAttributes(entry, destination)
        if entry.attributes.empty?
            return
        end

        withParent(path: File.join(root, entry.path.lchop('/'))) do |source|
            entry.attributes.split(',').each do |field|
                encoded, _, checksum = field.partition('=')
                name = String.new(encoded.hexbytes)

                if Default::OverlayAttributes.any? { |prefix| encoded.starts_with?(prefix) }
                    raise IO::Error.new(Default::Unsafe % entry.path)
                end

                length = LibC.readMountAttribute(source, name, nil, 0)

                if name.includes?('\0') || length < 0 || length > Default::AttributesLimit
                    raise IO::Error.new(Default::AttributeFailure % entry.path)
                end

                value = Bytes.new(length.to_i)

                unless LibC.readMountAttribute(source, name, value, value.size) == length &&
                       Digest::SHA512.hexdigest(value) == checksum &&
                       LibC.createMountAttribute(destination, name, value, value.size, 0).zero?
                    raise IO::Error.new(Default::AttributeFailure % entry.path)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.projectedMode(entry)
        acl = entry.attributes.split(',').any? { |field| Default::AccessRules.any? { |prefix| field.starts_with?(prefix) } }

        # chmod rewrites the ACL mask. The read-only mount enforces the write
        # restriction for these entries without changing the signed ACL.
        entry.mode.to_i(8) & (acl ? 0o777 : 0o555)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Private copies and image inputs are read-only projections. Never grant
    # set-id bits or widen access beyond the authenticated installation.
    private def self.projectMetadata(tree, entries)
        entries.reverse_each do |entry|
            path = File.join(tree, entry.path.lchop('/'))

            if entry.hardLink.empty? || entry.hardLink == entry.path
                File.chown(path: path, uid: entry.owner.to_i, gid: entry.group.to_i, follow_symlinks: false)

                unless entry.kind == File::Type::Symlink.to_s
                    File.chmod(path: path, permissions: projectedMode(entry: entry))
                end

                restoreAttributes(entry: entry, destination: path)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.inventoryPaths(tree, mount, result = Array(String).new)
        unless cacheMount(path: tree) == mount
            raise IO::Error.new(Default::Unsafe % tree)
        end

        info = File.info(path: tree, follow_symlinks: false)

        if info.directory?
            Dir.children(tree).sort.each do |name|
                inventoryPaths(tree: File.join(tree, name), mount: mount, result: result)
            end
        elsif !info.file? && !info.symlink?
            raise IO::Error.new(Default::Unsafe % tree)
        end

        result << tree
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Check every name including implicit parents and reject extra entries,
    # external hard links, changed link targets and substituted files.
    private def self.verifyProjection(tree, entries, scan = true, immutable = false)
        expected = Hash(String, Entry).new

        entries.each do |entry|
            if prior = expected[entry.path]?
                if prior.kind != File::Type::Directory.to_s || entry.kind != prior.kind || entry.attributes != prior.attributes ||
                   entry.mode != prior.mode || entry.owner != prior.owner || entry.group != prior.group
                    raise IO::Error.new(Default::ImageCollision % entry.path)
                end
            end

            expected[entry.path] = entry
        end

        parents = Default::MountPoints.map { |name| "/" + name }.to_set
        links = Hash(String, Tuple(UInt64, UInt64)).new
        counts = Hash(Tuple(UInt64, UInt64), Int64).new

        parents << String.new

        expected.each_key do |name|
            parent = File.dirname(name)

            unless name.starts_with?('/') && File.expand_path(name) == name && name != "/"
                raise IO::Error.new(Default::Unsafe % name)
            end

            while parent != "/"
                parents << parent
                parent = File.dirname(parent)
            end
        end

        unless File.info(path: tree, follow_symlinks: false).directory?
            raise IO::Error.new(Default::Unsafe % tree)
        end

        inventoryPaths(tree: tree, mount: cacheMount(path: tree)).each do |path|
            name = path.lchop(tree)
            entry = expected.delete(name)
            before = stamp(path: path)
            info = File.info(path: path, follow_symlinks: false)
            attrs = attributes(path: path, logical: name)

            unless entry
                unless parents.includes?(name) && info.directory? && info.owner_id == "0" && info.group_id == "0" &&
                       info.permissions.value & 0o022 == 0 && attrs.empty?
                    raise IO::Error.new(Default::Unsafe % path)
                end
            else
                mode = info.symlink? ? entry.mode.to_i(8) : projectedMode(entry: entry)

                unless info.type.to_s == entry.kind && info.permissions.value == mode &&
                       info.owner_id == entry.owner && info.group_id == entry.group && attrs == entry.attributes
                    raise IO::Error.new(Default::Changed % path)
                end

                if info.file?
                    group = entry.hardLink.empty? ? name : entry.hardLink
                    inode = {before[0].to_u64, before[1].to_u64}

                    unless links.fetch(group, inode) == inode
                        raise IO::Error.new(Default::Changed % path)
                    end

                    links[group] = inode
                    counts[inode] = counts.fetch(inode, before[5].to_i64) - 1

                    if scan
                        actual = capture(logical: name, path: path)

                        unless actual && actual.checksum == (entry.distributedChecksum || entry.checksum)
                            raise IO::Error.new(Default::Changed % path)
                        end
                    end
                elsif info.symlink? && (before[5] != 1 || Default::LinkSha + Digest::SHA512.hexdigest(File.readlink(path)) != entry.checksum)
                    raise IO::Error.new(Default::Changed % path)
                end
            end

            if immutable && !info.symlink?
                File.open(filename: path) do |file|
                    unless file.info.same_file?(info) && Core::Linux::Immutable.enabled?(file: file)
                        raise IO::Error.new(Default::Changed % path)
                    end
                end
            end

            unless before == stamp(path: path)
                raise IO::Error.new(Default::Changed % path)
            end
        end

        unless expected.empty? && counts.values.all?(&.zero?) && links.values.uniq.size == links.size
            raise IO::Error.new(Default::Changed % tree)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
