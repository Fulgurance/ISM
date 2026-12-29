module ISM::Core::Linux::Mount

    alias D = Default

    def self.privateTree
        if LibC.ismMount(source: nil, target: D::Root, filesystem: nil, flags: D::PrivateTree, options: nil).negative?
            raise IO::Error.from_errno(D::Failure % D::Root)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.release(path)
        if LibC.ismUnmount(target: path, flags: 0).negative?
            raise IO::Error.from_errno(D::Failure % path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.validate(path, image = true, squash = false)
        File.open(filename: path) do |file|
            buffer = StaticArray(UInt64, 32).new(0_u64)

            if LibC.openVolume(fd: file.fd, info: out info).negative? ||
               LibC.ismStatfs(fd: file.fd, result: buffer.to_unsafe).negative?
                raise IO::Error.from_errno(D::Failure % path)
            end

            unless (!image || buffer.first == (squash ? D::SquashMagic : D::Magic)) && info.flags & D::Restricted == D::Restricted
                raise IO::Error.new(D::Failure % path)
            end
        end
    rescue failure
        begin
            release(path: path)
        rescue cleanup
            ISM::Log.event(kind: D::Failure % path, status: ISM::Log::Default::Failed, detail: cleanup.class.name)
        end

        ISM::Error.propagate(failure)
    end

    def self.bind(source, path, image = true, squash = false)
        if LibC.ismMount(source: source, target: path, filesystem: nil, flags: D::Bind, options: nil).negative?
            raise IO::Error.from_errno(D::Failure % path)
        end

        unless image
            if LibC.ismMount(source: nil, target: path, filesystem: nil, flags: D::Bind | D::Remount | D::Restricted, options: nil).negative?
                error = IO::Error.from_errno(D::Failure % path)

                release(path: path)
                raise error
            end
        end

        validate(path: path, image: image, squash: squash)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Only probe a known descriptor. Failures with actual cache images are fatal.
    private def self.context(fd, probe, &)
        context = LibC.syscall(D::Open, D::Format.to_unsafe, D::CloseOnExec).to_i

        if context.negative?
            if probe && {Errno::ENOSYS, Errno::ENODEV}.includes?(Errno.value)
                return false
            end

            raise IO::Error.from_errno(D::Failure % D::Format)
        end

        begin
            if LibC.syscall(D::Configure, context, D::SetFd, D::Source.to_unsafe, Pointer(Void).null, fd).negative?
                if probe && {Errno::EINVAL, Errno::EOPNOTSUPP}.includes?(Errno.value)
                    return false
                end

                raise IO::Error.from_errno(D::Failure % D::Source)
            end

            yield context
            true
        ensure
            LibC.close(context)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.fileSupported?
        File.open(filename: D::Probe) do |file|
            context(fd: file.fd, probe: true) { nil }
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.supported?(squash : Bool)
        format = squash ? D::SquashFormat : D::Format
        descriptor = LibC.syscall(D::Open, format.to_unsafe, D::CloseOnExec).to_i

        if descriptor.negative?
            if {Errno::ENODEV, Errno::ENOSYS}.includes?(Errno.value)
                return false
            end

            raise IO::Error.from_errno(D::Failure % format)
        end

        LibC.close(descriptor)
        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.image(source : String, path, squash)
        if LibC.ismMount(source: source, target: path, filesystem: squash ? D::SquashFormat : D::Format, flags: D::Restricted, options: nil).negative?
            raise IO::Error.from_errno(D::Failure % path)
        end

        validate(path: path, squash: squash)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.image(source : IO::FileDescriptor, path, squash)
        if squash
            raise IO::Error.new(D::Failure % path)
        end

        context(fd: source.fd, probe: false) do |context|
            empty = Pointer(Void).null

            if LibC.syscall(D::Configure, context, D::SetFlag, D::ReadOnly.to_unsafe, empty, 0).negative? ||
               LibC.syscall(D::Configure, context, D::Create, empty, empty, 0).negative?
                raise IO::Error.from_errno(D::Failure % path)
            end

            mount = LibC.syscall(D::Mount, context, D::CloseOnExec, D::Restricted).to_i

            if mount.negative?
                raise IO::Error.from_errno(D::Failure % path)
            end

            begin
                if LibC.syscall(D::Move, mount, "".to_unsafe, D::CurrentDirectory, path.to_unsafe, D::EmptyPath).negative?
                    raise IO::Error.from_errno(D::Failure % path)
                end
            ensure
                LibC.close(mount)
            end
        end

        validate(path: path)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
