module ISM::Core::Linux::LoopDevice

    class Unsupported < IO::Error
    end

    private def self.status(fd : Int32, path : String)
        if LibC.fstat(fd: fd, buf: out info).negative?
            raise IO::Error.from_errno(Default::Failed % path)
        end

        info
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.open(path : String, writable = false, device = false)
        flags = Default::OpenFlags | (writable ? LibC::O_RDWR : LibC::O_RDONLY)
        fd = LibC.open(path, flags)

        if fd.negative?
            if device && (Errno.value == Errno::ENOENT || Errno.value == Errno::ENODEV)
                raise Unsupported.new(Default::Failed % path)
            end

            raise IO::Error.from_errno(Default::Failed % path)
        end

        IO::FileDescriptor.new(fd: fd)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.withImage(path : String, size : Int64, &)
        image = open(path: path)

        begin
            info = image.info

            unless info.file? && info.size == size && size > 0 && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                raise IO::Error.new(Default::Invalid % path)
            end

            yield image
        ensure
            image.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.configure(device, image, path) : Bool
        info = LibC::LoopInfo64.new(flags: Default::Flags)
        config = LibC::LoopConfig.new(fd: image.fd.to_u32, info: info)

        if LibC.deviceControl(fd: device.fd, request: Default::Configure, argument: pointerof(config)).negative?
            case Errno.value
            when Errno::EBUSY
                return false
            when Errno::ENOTTY, Errno::EOPNOTSUPP
                raise Unsupported.new(Default::Unsupported)
            else
                raise IO::Error.from_errno(Default::Failed % path)
            end
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.validate(device, image, number, size, path)
        backing = status(fd: image.fd, path: path)
        info = LibC::LoopInfo64.new
        bytes = 0_u64

        if LibC.deviceControl(fd: device.fd, request: Default::Status, argument: pointerof(info)).negative? ||
           LibC.deviceControl(fd: device.fd, request: Default::Size, argument: pointerof(bytes)).negative?
            raise IO::Error.from_errno(Default::Failed % path)
        end

        unless info.device == backing.st_dev && info.inode == backing.st_ino && info.number == number &&
               info.flags == Default::Flags && info.offset.zero? && info.limit.zero? && info.encryption.zero? &&
               size > 0 && backing.st_size == size && bytes == size
            raise IO::Error.new(Default::Invalid % path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.acquire(image, existing)
        control = open(path: Default::Control, writable: true, device: true)

        begin
            node = status(fd: control.fd, path: Default::Control)

            unless node.st_mode & LibC::S_IFMT == LibC::S_IFCHR && LibC.deviceMajor(device: node.st_rdev) == Default::ControlMajor &&
                   LibC.deviceMinor(device: node.st_rdev) == Default::ControlMinor
                raise IO::Error.new(Default::Invalid % Default::Control)
            end

            if LibC.flock(fd: control.fd, op: LibC::FlockOp::EX | LibC::FlockOp::NB).negative?
                if Errno.value == Errno::EAGAIN
                    return nil
                end

                raise IO::Error.from_errno(Default::Failed % Default::Control)
            end

            number = existing || LibC.deviceControl(fd: control.fd, request: Default::GetFree, argument: Pointer(Void).null)

            if number.negative?
                raise IO::Error.from_errno(Default::Failed % Default::Control)
            end

            path = Default::Prefix + number.to_s
            device = open(path: path, device: true)
            retained = false

            begin
                block = status(fd: device.fd, path: path)

                unless block.st_mode & LibC::S_IFMT == LibC::S_IFBLK && LibC.deviceMajor(device: block.st_rdev) == Default::LoopMajor
                    raise IO::Error.new(Default::Invalid % path)
                end

                if existing || configure(device: device, image: image, path: path)
                    minor = LibC.deviceMinor(device: block.st_rdev)
                    retained = true

                    return {device, number, path, minor}
                end
            ensure
                unless retained
                    device.close
                end
            end
        ensure
            control.close
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Exercise the actual ioctl before selecting a method for compilation.
    def self.unavailable : String?
        fd = LibC.createCommandFile(name: Default::Probe, flags: Default::CloseOnExec)

        if fd.negative?
            raise IO::Error.from_errno(Default::Failed % Default::Probe)
        end

        image = IO::FileDescriptor.new(fd: fd)

        begin
            if LibC.ftruncate(fd: fd, length: Default::ProbeSize).negative?
                raise IO::Error.from_errno(Default::Failed % Default::Probe)
            end

            withDevice(image: image, size: Default::ProbeSize) { nil }
        ensure
            image.close
        end
    rescue error : Unsupported
        error.message || Default::Unsupported
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Hold a reference until the caller has established the next kernel reference.
    def self.withDevice(image : IO::FileDescriptor, size : Int64, existing : Int32? = nil, &)
        delay = Default::RetryDelay

        Default::Attempts.times do |attempt|
            if result = acquire(image: image, existing: existing)
                device, number, path, minor = result

                begin
                    validate(device: device, image: image, number: number, size: size, path: path)

                    value = yield path, number, "#{Default::LoopMajor}:#{minor}"

                    validate(device: device, image: image, number: number, size: size, path: path)

                    return value
                ensure
                    device.close
                end
            end

            if attempt + 1 < Default::Attempts
                sleep(delay)

                delay = {delay * 2, Default::MaximumRetryDelay}.min
            end
        end

        raise IO::Error.new(Default::Busy % Default::Attempts)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
