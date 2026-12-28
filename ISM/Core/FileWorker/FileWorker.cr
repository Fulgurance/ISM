module ISM::Core::FileWorker

    alias D = Default

    def self.verify
        path = D::Program

        loop do
            info = File.info(path, follow_symlinks: false)

            unless info.owner_id == "0" && (info.permissions.value & 0o6022).zero? &&
                   (path == D::Program ? info.file? : info.directory?)
                raise IO::Error.new(D::Missing)
            end

            if path == "/"
                break
            end

            path = File.dirname(path)
        end

        unless Process.run(command: D::Program, clear_env: true, input: IO::Memory.new, output: :close, error: :close).success?
            raise IO::Error.new(D::Missing)
        end
    rescue failure : File::Error
        raise IO::Error.new(D::Missing, cause: failure)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Pin every directory before opening the next component. Never follow a workspace link.
    private def self.parent(path : String)
        parts = path.split('/', remove_empty: true)

        if !path.starts_with?('/') || parts.empty? || parts.any? { |part| part == "." || part == ".." || part.includes?('\0') }
            raise IO::Error.new(D::Unsafe % path)
        end

        fd = LibC.open("/", D::Directory)

        parts[0...-1].each do |part|
            if fd < 0
                raise IO::Error.new(D::Unsafe % path)
            end

            child = LibC.openat(fd, part, D::Directory)

            LibC.close(fd)
            fd = child
        end

        if fd < 0
            raise IO::Error.new(D::Unsafe % path)
        end

        IO::FileDescriptor.new(fd)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.readFile(directory, name, optional = false)
        fd = LibC.openat(directory.fd, name, D::Flags)

        if fd < 0
            if optional && Errno.value == Errno::ENOENT
                return nil
            end

            raise IO::Error.new(D::Unsafe % name)
        end

        stream = IO::FileDescriptor.new(fd)

        unless stream.info.file?
            stream.close
            raise IO::Error.new(D::Unsafe % name)
        end

        stream
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.stage(destination, mode, append, &)
        directory = parent(path: destination)
        name = File.basename(destination)
        previous = readFile(directory: directory, name: name, optional: true)
        temporary = D::Prefix + Random::Secure.hex(16)
        fd = LibC.openat(directory.fd, temporary, D::Create, 0o600)

        if fd < 0
            raise IO::Error.new(D::Unsafe % destination)
        end

        output = IO::FileDescriptor.new(fd)
        digest = Digest::SHA256.new

        if append && previous
            digest.update(previous)
            previous.rewind
            IO.copy(previous, output)
            output.flush
        end

        yield output, digest

        output.flush
        check = readFile(directory: directory, name: temporary).not_nil!
        permissions = (previous.try(&.info.permissions.value) || mode) & 0o777

        unless output.info.same_file?(check.info) && digest.final == Digest::SHA256.new.update(check).final && LibC.fchmod(output.fd, permissions) == 0 &&
               LibC.renameat(directory.fd, temporary, directory.fd, name) == 0
            raise IO::Error.new(D::Failed % destination)
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if output && directory && temporary
            LibC.unlinkat(directory.fd, temporary, 0)
        end

        check.try &.close
        output.try &.close
        previous.try &.close
        directory.try &.close
    end

    def self.write(path : String, data : String, append : Bool)
        stage(destination: path, mode: 0o644, append: append) do |output, digest|
            input = IO::Memory.new

            input << data << '\n'
            digest.update(input.to_slice)
            input.rewind
            sendBytes(input: input, output: output, destination: path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.copy(source : String, destination : String, append = false, trusted = false)
        directory = parent(path: source)
        input = readFile(directory: directory, name: File.basename(source)).not_nil!

        stage(destination: destination, mode: trusted ? 0o644 : input.info.permissions.value, append: append) do |output, digest|
            digest.update(input)
            input.rewind

            if trusted
                IO.copy(input, output)
                next
            end

            sendBytes(input: input, output: output, destination: destination)
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        input.try &.close
        directory.try &.close
    end

    private def self.sendBytes(input, output, destination)
        status = Process.run(command: D::Program, clear_env: true, input: input, output: output, error: :close)

        unless status.success?
            raise IO::Error.new(D::Failed % destination)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.transfer(pairs)
        if pairs.map(&.[1]).uniq.size != pairs.size
            raise IO::Error.new(D::Unsafe % pairs.first[1])
        end

        pairs.each_slice(D::Parallel) do |group|
            completed = Channel(Exception?).new(group.size)

            group.each do |pair|
                spawn do
                    begin
                        copy(source: pair[0], destination: pair[1])
                        completed.send(nil)
                    rescue failure
                        completed.send(failure)
                    end
                end
            end

            failures = Array.new(group.size) { completed.receive }.compact

            unless failures.empty?
                raise failures.first
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
