module ISM::Core::Measurement

    alias D = Default
    alias Policy = Security::Policy::Default

    @@compiler : String?

    alias Counts = Hash(Int32, UInt64)
    alias Evidence = NamedTuple(software: String, installer: String, architecture: String, pass: String,
                                options: Array(String), environment: String, backend: String, command: String,
                                time: Int64, counters: Counts)

    private def self.check(path, directory)
        info = File.info(path: path, follow_symlinks: false)

        unless (directory ? info.directory? : info.file?) && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
            raise IO::Error.new(D::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.collect(backend, executable, arguments, input, output, error)
        unless D::Backends.includes?(backend)
            raise IO::Error.new(D::Invalid)
        end

        fd = LibC.createCommandFile("ism-counts", 0_u32)

        if fd < 0
            raise IO::Error.new(D::Failed)
        end

        result = IO::FileDescriptor.new(fd: fd)
        result.close_on_exec = false

        id = Security::Default::Id.to_s
        args = [backend, id, id, fd.to_s, executable] + arguments

        process = Security.runAsSuperUser(propagate: true) do
            check(path: D::Monitor, directory: false)
            check(path: File.dirname(D::Monitor), directory: true)

            Process.new(command: D::Monitor, args: args, shell: false, clear_env: true,
                        env: TaskWorkspace::Default::Environment, input: input, output: output, error: error)
        end

        result.close_on_exec = true

        status = process.wait

        if status.exit_signal? || status.exit_code == 125
            ISM::Log.event(kind: ISM::Log::Default::Command, status: ISM::Log::Default::Failed, detail: D::Failed)
        end

        counters = Counts.new

        if status.success?
            result.rewind

            D::Counters.times do |index|
                value = result.read_bytes(UInt64, IO::ByteFormat::LittleEndian)

                unless value.zero?
                    counters[index] = value
                end
            end

            unless result.read_byte.nil? && counters.has_key?(CallFilter::Native.number("execve")) && !counters.has_key?(D::Counters - 1)
                raise IO::Error.new(D::Failed)
            end
        end

        {status, counters}
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        result.try &.close
    end

    def self.resolve(state)
        if state == Policy::Off
            return ""
        end

        if File.file?(D::Monitor) && File::Info.executable?(D::Monitor)
            D::Backends.each do |backend|
                status, _ = collect(backend: backend, executable: Worker::Default::Launcher, arguments: Worker::Default::Probe,
                                    input: Process::Redirect::Close, output: Process::Redirect::Close, error: Process::Redirect::Close)

                if status.success?
                    puts (backend == D::Backends.first ? D::Active : D::Fallback).colorize(Colour::Default::Amber)
                    return backend
                end
            end
        end

        if state == Policy::Required
            raise IO::Error.new(D::Unavailable)
        end

        puts D::Skipped.colorize(Colour::Default::Amber)
        ""
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.identity(create : Bool)
        path = File.join(D::Directory, D::Secret)

        if create && !File.info?(path: path, follow_symlinks: false)
            fd = LibC.open(path, LibC::O_CREAT | LibC::O_EXCL | LibC::O_WRONLY | LibC::O_CLOEXEC, 0o600)

            if fd < 0
                raise IO::Error.new(D::Invalid)
            end

            file = IO::FileDescriptor.new(fd: fd)

            begin
                bytes = Random::Secure.random_bytes(Integrity::Default::SeedBytes)

                begin
                    file.write(bytes)
                    file.flush
                ensure
                    bytes.fill(0_u8)
                end
            ensure
                file.close
            end
        end

        check(path: path, directory: false)

        unless File.info(path).permissions.value == 0o600 && File.size(path) == Integrity::Default::SeedBytes
            raise IO::Error.new(D::Invalid)
        end

        File.read(path).to_slice.dup
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.record(owner : Software?, key, backend, counters)
        info = owner.try &.information
        pass = info.try(&.getEnabledPass).to_s
        options = info.try(&.options.select(&.active).map(&.name).sort) || [] of String
        installer = owner.try(&.measurementRecipe).to_s
        software = info.try(&.fullVersionName) || D::Kernel
        tools = info.try(&.buildDependencies.map(&.fullVersionName).sort)
        context = {Ism.buildSettings.toData, tools, info.try(&.providerFingerprint), info.try(&.bootstrapReleases),
                   info.try(&.providerSelections), info.try(&.selectedDependencies), info.try(&.compilationGrants), (@@compiler ||= Worker.compilerIdentity)}
        environment = Digest::SHA512.hexdigest(context.to_json)
        evidence = {software: software, installer: installer, architecture: CallFilter::Default::Architecture,
                    pass: pass.empty? ? "Normal" : pass, options: options, environment: environment,
                    backend: backend, command: key, time: Time.utc.to_unix_ms, counters: counters}
        message = evidence.to_json
        selection = Digest::SHA512.hexdigest({software, installer, pass, options, environment, backend}.to_json)
        directory = File.join(D::Directory, selection)
        name = Random::Secure.hex(16)

        Security.runAsSuperUser(propagate: true) do
            [D::Directory, directory].each do |path|
                unless File.info?(path: path, follow_symlinks: false)
                    Dir.mkdir(path: path, mode: 0o700)
                end

                check(path: path, directory: true)
            end

            signature = Integrity::Signing.sign(seed: identity(create: true), message: D::Domain + message)
            temporary = File.join(D::Directory, name)

            File.write(temporary, signature + "\n" + message, perm: 0o600)
            File.rename(old_filename: temporary, new_filename: File.join(directory, name + D::Extension))
        end

        ISM::Log.event(kind: ISM::Log::Default::Command, status: ISM::Log::Default::Completed, detail: selection)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.locate(software : String, installer : String)
        matches = Security.runAsSuperUser(propagate: true) do
            unless Dir.exists?(D::Directory)
                raise ArgumentError.new(D::Missing)
            end

            check(path: D::Directory, directory: true)

            Dir.children(D::Directory).sort.compact_map do |id|
                unless D::Name.matches?(id)
                    next
                end

                directory = File.join(D::Directory, id)

                check(path: directory, directory: true)

                name = Dir.children(directory).find { |item| D::Summary.matches?(item) }

                if name
                    row = authenticate(content: PatchInformation.readRegular(path: File.join(directory, name)))

                    if row[:software] == software && row[:installer] == installer
                        directory
                    end
                end
            end
        end

        if matches.empty?
            raise ArgumentError.new(D::Missing)
        elsif matches.size > 1
            raise ArgumentError.new(([D::Ambiguous] + matches).join('\n'))
        end

        matches.first
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.read(directory : String)
        unless File.dirname(directory) == D::Directory && D::Name.matches?(File.basename(directory))
            raise IO::Error.new(D::Invalid)
        end

        Security.runAsSuperUser(propagate: true) do
            check(path: D::Directory, directory: true)
            check(path: directory, directory: true)

            Dir.children(directory).sort.map do |name|
                unless D::Summary.matches?(name)
                    raise IO::Error.new(D::Invalid)
                end

                authenticate(content: PatchInformation.readRegular(path: File.join(directory, name)))
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.authenticate(content : String)
        signature, _, message = content.partition('\n')
        publicKey = Security.runAsSuperUser(propagate: true) do
            check(path: D::Directory, directory: true)
            Integrity::Signing.publicKey(seed: identity(create: false))
        end

        unless Integrity::Signing.valid?(publicKey: publicKey, message: D::Domain + message, signature: signature)
            raise IO::Error.new(D::Invalid)
        end

        Evidence.from_json(message)
    rescue failure
        ISM::Error.propagate(failure)
    end

end
