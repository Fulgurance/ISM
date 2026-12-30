module ISM::Core::Elf::Inspection

    alias D = Default
    alias Policy = Security::Policy::Default

    private def self.trusted(path, directory = false)
        info = File.info(path: path, follow_symlinks: false)

        unless (directory ? info.directory? : info.file?) && info.owner_id == "0" && (info.permissions.value & 0o6022).zero? &&
               File.realpath(path) == path
            raise IO::Error.new(D::Invalid + " " + path)
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.missing(method)
        Embedded.open(name: Embedded::Default::Elf).close
        Worker.identities(count: D::First + 1)

        if method == D::External || method == D::Loader
            trusted(path: D::Tools, directory: true)

            Dir.glob(File.join(D::Tools, "**", "*"), match: File::MatchOptions::DotFiles) do |path|
                trusted(path: path, directory: File.info(path: path, follow_symlinks: false).directory?)
            end

            trusted(path: File.join(D::Tools, "snapshot"), directory: true)
            trusted(path: File.join(D::Tools, "readelf"))
            trusted(path: File.join(D::Tools, "ldconfig"))
        elsif method == D::Native && !["/usr/lib64", "/lib64", "/lib/x86_64-linux-gnu", "/usr/lib", "/lib"].any? { |base| File.file?(File.join(base, D::Library)) }
            return D::Library
        end

        nil
    rescue File::NotFoundError | Worker::MissingRange
        D::Missing
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.methodFor(settings)
        rules = Security::Resolution.parse(data: settings.fallbackRules)
        decision = Security::Resolution.resolve(name: D::Inspection, state: Policy::Required, rules: rules) do |name|
            missing(method: name)
        end

        decision.selected.name
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.budget
        available = File.read("/proc/meminfo")[/^MemAvailable:\s+(\d+)/m, 1].to_i64 * 1024
        maximum = "/sys/fs/cgroup/memory.max"

        if File.file?(maximum) && (limit = File.read(maximum).strip.to_i64?)
            available = Math.min(available, limit - File.read("/sys/fs/cgroup/memory.current").strip.to_i64)
        end

        Math.min(available // 4, 512_i64 << 20)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.snapshot(input, size, temporary)
        if size <= 0 || size > D::Maximum
            raise IO::Error.new(D::Invalid)
        end

        fd = temporary ? -1 : LibC.createCommandFile(name: D::Memfd, flags: 3_u32)

        if !temporary && fd < 0 && !Errno.value.in?(Errno::ENOSYS, Errno::EOPNOTSUPP)
            raise IO::Error.from_errno(D::Invalid)
        end

        writer = if fd >= 0
                     IO::FileDescriptor.new(fd: fd)
                 else
                     file = File.tempfile(prefix: D::Memfd, suffix: nil)

                     File.delete(path: file.path)
                     file
                 end

        input.rewind

        unless IO.copy(input, writer, size) == size
            raise IO::Error.new(D::Invalid)
        end

        writer.flush

        if fd >= 0 && (LibC.fcntl(fd, 1033, D::Seals) != 0 || LibC.fcntl(fd, 1034, 0) != D::Seals)
            raise IO::Error.new(D::Invalid)
        end

        path = "/proc/self/fd/#{writer.fd}"

        File.open(filename: path)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        writer.try(&.close)
    end

    private def self.reserve
        Security.runAsSuperUser(propagate: true) do
            Dir.mkdir_p(path: D::Empty, mode: 0o700)
            trusted(path: D::Empty, directory: true)

            D::Jobs.times do |index|
                slot = D::First + index

                begin
                    uid, gid = Worker.identities(count: slot + 1)
                rescue Worker::MissingRange
                    break
                end

                path = File.join(D::Empty, (uid + slot).to_s)
                lock = File.open(filename: path, mode: "a", perm: 0o600)

                if LibC.flock(lock.fd, LibC::FlockOp.new(6)) == 0
                    return {lock, uid + slot, gid + slot}
                end

                lock.close
            end

            nil
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.launch(input, reservation, method)
        _, uid, gid = reservation
        root = method.in?(D::External, D::Loader) ? D::Tools : D::Empty

        Security.runAsSuperUser(propagate: true) do
            Embedded.withProgram(name: Embedded::Default::Elf) do |path|
                Process.new(command: path, args: [uid.to_s, gid.to_s, Process.pid.to_s, method],
                    input: input, output: Process::Redirect::Pipe, error: Process::Redirect::Close, chdir: root,
                    env: D::Environment, clear_env: true)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.response(process)
        pipe = process.output.as(IO::FileDescriptor)
        pipe.read_timeout = 30.seconds
        output = IO::Memory.new

        if IO.copy(pipe, output, D::Limit + 1) > D::Limit || !process.wait.success?
            raise IO::Error.new(D::Invalid)
        end

        output.to_s
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        terminate(process: process)
    end

    private def self.terminate(process)
        unless process.terminated?
            process.signal(Signal::KILL)
            process.wait
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.finish(process, reservation, input, method)
        result = Result.from_json(response(process: process))
        external = method == D::External
        bits, order, machine = result[:architecture]

        unless result[:method] == (external ? D::Decode : D::Native) && bits.in?(1, 2) && order.in?(1, 2) &&
               machine > 0 && result[:needed].size <= 65536 && result[:needed].all? { |item| !item.empty? && !item.matches?(/[[:cntrl:]]/) }
            raise IO::Error.new(D::Invalid)
        end

        if external
            input.rewind

            output = response(process: launch(input: input, reservation: reservation, method: method))
            values = Hash(String, Array(String)).new { |hash, key| hash[key] = [] of String }

            output.scan(LibraryDependencies::Default::DynamicEntry) { |match| values[match[1]] << match[2] }

            unless output.includes?(LibraryDependencies::Default::DynamicSectionHeader) || output.includes?(LibraryDependencies::Default::NoDynamicSection)
                raise IO::Error.new(D::Invalid)
            end

            unless values["NEEDED"] == result[:needed] && values["SONAME"] == [result[:soname]].compact &&
                   values["RPATH"] == [result[:rpath]].compact && values["RUNPATH"] == [result[:runpath]].compact
                raise IO::Error.new(D::Invalid)
            end

            return result.merge(method: method)
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.inspectFiles(paths, &block : String, Result ->)
        if paths.empty?
            return
        end

        method = methodFor(settings: Ism.buildSettings)
        queue = paths.dup
        live = [] of Tuple(String, Process, Tuple(File, Int32, Int32), File)

        until queue.empty?
            remaining = budget

            while live.size < D::Jobs && !queue.empty?
                path = queue.first
                size = File.size(path)

                if !live.empty? && size > remaining
                    break
                end

                reservation = reserve

                unless reservation
                    break
                end

                begin
                    fd = LibC.open(path, LibC::O_RDONLY | LibC::O_CLOEXEC | LibC::O_NOFOLLOW | LibC::O_NONBLOCK)

                    if fd < 0
                        raise IO::Error.from_errno(D::Invalid)
                    end

                    source = IO::FileDescriptor.new(fd: fd)

                    unless source.info.file? && source.info.size == size
                        raise IO::Error.new(D::Invalid)
                    end

                    input = snapshot(input: source, size: size, temporary: size > remaining)
                    process = launch(input: input, reservation: reservation, method: method == D::External ? D::Decode : method)
                    live << {queue.shift, process, reservation, input}
                    remaining -= size
                rescue failure
                    reservation.first.close
                    input.try(&.close)
                    raise failure
                ensure
                    source.try(&.close)
                end
            end

            if live.empty?
                raise IO::Error.new(D::NoSlot)
            end

            live.each do |path, process, reservation, input|
                result = finish(process: process, reservation: reservation, input: input, method: method)

                yield path, result
                input.close
                reservation.first.close
            end

            live.clear
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        live.try(&.each do |_, child, lease, file|
            terminate(process: child)
            file.close
            lease.first.close
        end)
    end

    def self.verified(input, digest : Digest::SHA512? = nil)
        method = methodFor(settings: Ism.buildSettings)
        reservation = reserve || raise IO::Error.new(D::NoSlot)
        file = snapshot(input: input, size: input.info.size, temporary: input.info.size > budget)

        if digest
            digest.update(file)
            file.rewind
        end

        process = launch(input: file, reservation: reservation, method: method == D::External ? D::Decode : method)

        finish(process: process, reservation: reservation, input: file, method: method)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        file.try(&.close)
        reservation.try(&.first.close)
    end

    def self.loader(path)
        if reason = missing(method: D::Cache)
            raise IO::Error.new(reason)
        end

        reservation = reserve || raise IO::Error.new(D::NoSlot)
        fd = LibC.open(path, LibC::O_RDONLY | LibC::O_CLOEXEC | LibC::O_NOFOLLOW | LibC::O_NONBLOCK)

        if fd < 0
            raise IO::Error.from_errno(D::Invalid)
        end

        source = IO::FileDescriptor.new(fd: fd)

        file = begin
            unless source.info.file? && source.info.size <= D::Limit
                raise IO::Error.new(D::Invalid)
            end

            snapshot(input: source, size: source.info.size, temporary: false)
        ensure
            source.close
        end

        data = response(process: launch(input: file, reservation: reservation, method: D::Cache))
        mappings = Array(Mapping).from_json(data)

        mappings.each do |entry|
            unless entry[:path].starts_with?("/") && !entry[:name].includes?('/') && !entry[:name].empty?
                raise IO::Error.new(D::Invalid)
            end
        end

        if methodFor(settings: Ism.buildSettings) == D::External
            if error = missing(method: D::Loader)
                raise IO::Error.new(error)
            end

            file.rewind

            text = response(process: launch(input: file, reservation: reservation, method: D::Loader))
            rows = text.lines.compact_map do |line|
                if match = LibraryDependencies::Default::LoaderCacheEntry.match(line)
                    {match[1], match[2]}
                end
            end

            unless rows == mappings.map { |entry| {entry[:name], entry[:path]} }
                raise IO::Error.new(D::Invalid)
            end
        end

        mappings
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        file.try(&.close)
        reservation.try(&.first.close)
    end
end
