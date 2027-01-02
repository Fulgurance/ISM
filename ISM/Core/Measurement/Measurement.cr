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

            ISM::Core::Operation.launch(command: D::Monitor, args: args, shell: false, clear_env: true,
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

        settings = Ism.buildSettings
        rules = Security::Resolution.parse(data: settings.fallbackRules)
        decision = Security::Resolution.resolve(name: Policy::Measurement, state: state, rules: rules) do |method|
            if reason = Security::Resolution.unavailable(method: method, settings: settings)
                next reason
            end

            status, _ = collect(backend: method.downcase, executable: Worker::Default::Launcher, arguments: Worker::Default::Probe,
                                input: Process::Redirect::Close, output: Process::Redirect::Close, error: Process::Redirect::Close)

            if !status.exit_signal? && status.exit_code == 126
                next Policy::UnavailableReason
            end

            unless status.success?
                raise IO::Error.new(D::Failed)
            end

            nil
        end

        unless decision.reason.empty?
            puts decision.reason.colorize(Colour::Default::Amber)
        end

        Ism.measurementReason = decision.reason
        puts (decision.selected.name == Policy::Bpf ? D::Active : D::Fallback).colorize(Colour::Default::Amber)
        decision.selected.name.downcase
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
                bytes = ISM::Core::Memory::Secret.generate(size: Integrity::Default::SeedBytes)

                begin
                    file.sync = true

                    bytes.access { |material| file.write(material) }
                    file.flush
                ensure
                    bytes.close
                end
            ensure
                file.close
            end
        end

        check(path: path, directory: false)

        unless File.info(path).permissions.value == 0o600 && File.size(path) == Integrity::Default::SeedBytes
            raise IO::Error.new(D::Invalid)
        end

        ISM::Core::Memory::Secret.load(path: path, size: Integrity::Default::SeedBytes)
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
        context = {Ism.buildSettings.toData, tools, owner.try(&.sourceDigests), info.try(&.appliedPatches.map(&.toData)), info.try(&.buildEnvironmentDigest), info.try(&.providerFingerprint), info.try(&.bootstrapReleases),
                   info.try(&.providerSelections), info.try(&.selectedDependencies), info.try(&.compilationGrants), (@@compiler ||= Worker.compilerIdentity)}
        environment = Digest::SHA512.hexdigest(context.to_json)
        evidence = {software: software, installer: installer, architecture: CallFilter::Default::Architecture,
                    pass: pass.empty? ? "Normal" : pass, options: options, environment: environment,
                    backend: backend, command: key, time: Time.utc.to_unix_ms, counters: counters}

        if @@session
            @@rows << evidence
        elsif owner.nil?
            Security.runAsSuperUser(propagate: true) do
                unless Dir.exists?(D::Directory)
                    Dir.mkdir(path: D::Directory, mode: 0o700)
                end

                check(path: D::Directory, directory: true)

                message = evidence.to_json
                signature = Integrity::Signing.sign(seed: identity(create: true), message: D::Kernel + message)
                path = File.join(D::Directory, D::Kernel + Random::Secure.hex(16) + D::Extension)

                File.write(path, signature + "\n" + message, perm: 0o600)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
