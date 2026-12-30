module ISM::Core::Linux::Ownership

    # Open each child relative to its pinned parent. O_PATH never opens a
    # device for I/O and O_NOFOLLOW pins a symlink itself.
    private def self.visit(parent, name, path, excluded, depth)
        if excluded.includes?(path)
            return
        end

        if depth > Default::Limit
            raise IO::Error.new(Default::Failure % path)
        end

        fd = LibC.openat(parent, name, Default::PathFlags)

        if fd.negative?
            raise IO::Error.from_errno(Default::Failure % path)
        end

        begin
            if LibC.fstat(fd: fd, buf: out stat).negative?
                raise IO::Error.from_errno(Default::Failure % path)
            end

            if depth.zero? && stat.st_mode & LibC::S_IFMT != LibC::S_IFDIR
                raise IO::Error.new(Default::Failure % path)
            end

            if stat.st_uid != 0 || stat.st_gid != 0
                if LibC.changeOwnerAt(fd: fd, path: "", uid: 0_u32, gid: 0_u32, flags: Default::EmptyPathNoFollow).negative?
                    raise IO::Error.from_errno(Default::Failure % path)
                end
            end

            if stat.st_mode & LibC::S_IFMT == LibC::S_IFDIR
                Dir.each_child(File.join(Metadata::Default::Descriptors, fd.to_s)) do |child|
                    visit(parent: fd, name: child, path: File.join(path, child), excluded: excluded, depth: depth + 1)
                end
            end
        ensure
            LibC.close(fd)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.sweep(root : String, excluded : Set(String)) : Bool
        if root == "/" || File.realpath(root) != root || !File.info(path: root, follow_symlinks: false).directory?
            raise IO::Error.new(Default::Failure % root)
        end

        unless Dir.exists?(Metadata::Default::Descriptors)
            return false
        end

        visit(parent: Linux::Default::CurrentDirectory, name: root, path: root, excluded: excluded, depth: 0)
        true
    rescue failure
        ISM::Error.propagate(failure)
    end
end
