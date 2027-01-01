module ISM::Core::Linux::VolumeProbe

    alias D = Default
    record Evidence, kind : String, uuid : String, table : String, device : String, capacity : UInt64

    private def self.read(input : IO::FileDescriptor?, path : String)
        uid, gid = Worker.identities(count: D::Range)
        slot = D::Range - 1
        utility = TaskWorkspace.cleanupUtility? || raise IO::Error.new(Worker::Default::MissingPrivilegesUtility)
        binary = TaskProgram.open(name: TaskProgram::Default::VolumeProbe)

        begin
            arguments = ["--reuid=#{uid + slot}", "--regid=#{gid + slot}", "--clear-groups", "--no-new-privs",
                         "--", Worker::Default::Launcher] + Worker::Default::InventoryLaunch + [binary.fd.to_s, Worker::Default::Program]

            Worker::Default::Libraries.each do |directory|
                if Dir.exists?(directory)
                    arguments.concat(["--ro-bind", directory, directory])
                end
            end

            arguments.concat(["--", Worker::Default::Program])

            unless input
                arguments << D::Ready
            end

            binary.close_on_exec = false
            task = ISM::Core::Operation.launch(command: utility, args: arguments, input: input || Process::Redirect::Close,
                               output: Process::Redirect::Pipe, clear_env: true, chdir: "/")

            output = IO::Memory.new
            status = nil

            # Close the bounded pipe before waiting, including when a rejected probe prints nothing.
            begin
                IO.copy(task.output, output, D::Maximum + 1)
            ensure
                task.output.close
                status = task.wait
            end

            unless status.try(&.success?) && output.size.in?(1..D::Maximum)
                raise IO::Error.new(D::Failure % path)
            end

            output.to_s
        ensure
            binary.close
        end
    rescue Worker::MissingRange
        raise IO::Error.new(D::Missing)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.preflight
        unless read(input: nil, path: D::Ready) == D::Ready
            raise IO::Error.new(D::Failure % D::Ready)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.capacity(fd, path)
        bytes = 0_u64

        unless LibC.deviceControl(fd, D::Capacity, pointerof(bytes)) == 0 && bytes > 0
            raise IO::Error.new(D::Failure % path)
        end

        bytes
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.device(fd, path)
        unless LibC.fstat(fd, out info) == 0 && info.st_mode & LibC::S_IFMT == LibC::S_IFBLK
            raise IO::Error.new(D::Failure % path)
        end

        "#{LibC.deviceMajor(device: info.st_rdev)}:#{LibC.deviceMinor(device: info.st_rdev)}"
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.withDevice(path, &)
        canonical = File.realpath(path: path)

        unless canonical.matches?(ISM::Storage::Default::DiskPath)
            raise IO::Error.new(D::Failure % path)
        end

        fd = LibC.open(canonical, LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC)

        if fd.negative?
            raise IO::Error.from_errno(D::Failure % path)
        end

        input = IO::FileDescriptor.new(fd: fd)

        begin
            number = device(fd: fd, path: path)
            bytes = capacity(fd: fd, path: path)
            values = read(input: input, path: path).split('|')

            unless values.size == 4 && values.all? { |value| value.matches?(D::Value) } &&
                   bytes == capacity(fd: fd, path: path) && File.realpath(path: path) == canonical
                raise IO::Error.new(D::Failure % path)
            end

            kind, uuid, size, table = values

            if D::FileSystems.includes?(kind) || !size.empty?
                declared = size.to_u64?

                unless declared && declared > 0 && declared <= bytes
                    raise IO::Error.new(D::Failure % path)
                end
            end

            current = File.info(path: canonical, follow_symlinks: false)

            unless current.type.block_device? && File.same?(path1: path, path2: File.join(Linux::Mount::Default::Descriptors, fd.to_s), follow_symlinks: true)
                raise IO::Error.new(D::Failure % path)
            end

            yield Evidence.new(kind: kind, uuid: uuid, table: table, device: number, capacity: bytes), input
        ensure
            input.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.inspectDevice(path)
        withDevice(path: path) { |evidence, _| evidence }
    rescue failure
        ISM::Error.propagate(failure)
    end
end
