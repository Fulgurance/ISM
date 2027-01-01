module ISM::Core::Linux::Mount

    record Ownership, path : String, namespace : UInt64, id : UInt64

    # Resolve thread-local proc entries on the namespace owner, never on an IO pool thread.
    private def self.descriptor(path)
        fd = LibC.open(path, LibC::O_RDONLY | LibC::O_CLOEXEC)

        if fd.negative?
            raise IO::Error.from_errno(D::Missing % path)
        end

        IO::FileDescriptor.new(fd: fd)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.mountInfo
        input = descriptor(path: D::MountInfo)

        input.gets_to_end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        input.try(&.close)
    end

    def self.unique(fd)
        unless LibC.mountInformation(fd, "", D::Empty, D::Unique, out info) == 0 && info.mask & D::Unique != 0
            raise IO::Error.new(D::Missing % D::Namespace)
        end

        info.mountId
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.namespace
        file = descriptor(path: D::Namespace)

        begin
            if LibC.fstat(file.fd, out info).negative?
                raise IO::Error.from_errno(D::Missing % D::Namespace)
            end

            info.st_ino.to_u64
        ensure
            file.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.confirm(owner)
        unless owner.namespace == namespace && directory(path: owner.path) { |fd| unique(fd: fd) } == owner.id
            raise IO::Error.new(D::Unsafe % owner.path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Pin the parent on every attempt. Refuse stacked or replaced mounts and unexpected children.
    def self.undo(owner)
        path = owner.path

        D::BusyRetries.times do |attempt|
            points = mountInfo.lines.map { |line| line.split[4] }

            if points.count(path) != 1 || points.any? { |point| point.starts_with?(path + "/") }
                raise IO::Error.new(D::Unsafe % path)
            end

            released = directory(path: File.dirname(path)) do |parent|
                name = File.basename(path)
                pinned = File.join(D::Descriptors, parent.to_s, name)

                confirm(owner: owner)

                unless LibC.mountInformation(parent, name, LibC::AT_SYMLINK_NOFOLLOW, D::Unique, out info) == 0 &&
                       info.mask & D::Unique != 0 && info.mountId == owner.id
                    raise IO::Error.new(D::Unsafe % path)
                end

                if LibC.ismUnmount(pinned, D::NoFollow) == 0
                    true
                elsif Errno.value == Errno::EBUSY && attempt + 1 < D::BusyRetries
                    false
                else
                    raise IO::Error.from_errno(D::Unsafe % path)
                end
            end

            if released
                return
            end

            sleep D::Pause
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.rollback(mounts)
        complete = true

        mounts.reverse_each do |owner|
            begin
                undo(owner: owner)
            rescue failure
                complete = false

                ISM::Log.event(kind: D::Event, status: D::Rejected, detail: owner.path)
                STDERR.puts ISM::Storage::Default::CleanupError % owner.path
            end
        end

        complete
    rescue failure
        ISM::Error.propagate(failure)
    end
end
