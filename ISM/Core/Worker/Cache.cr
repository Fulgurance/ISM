class ISM::Core::Worker

    private def cache
        directory = File.join(TaskWorkspace::Default::Base, Default::Cache)

        unless File.info?(path: directory, follow_symlinks: false)
            Dir.mkdir(path: directory, mode: 0o700)
        end

        info = File.info(path: directory, follow_symlinks: false)

        unless info.directory? && info.owner_id == "0" && info.permissions.value == 0o700
            raise IO::Error.new(Default::Unsafe)
        end

        directory
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def seed(directory : String)
        path = File.join(directory, Default::Key)

        unless File.info?(path: path, follow_symlinks: false)
            secret = ISM::Core::Memory::Secret.generate(size: Integrity::Default::SeedBytes)

            begin
                File.open(filename: path, mode: "w", perm: 0o600) do |file|
                    file.sync = true

                    secret.access { |material| file.write(material) }
                end
            ensure
                secret.close
            end
        end

        info = File.info(path: path, follow_symlinks: false)

        unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o077).zero? && info.size == Integrity::Default::SeedBytes
            raise IO::Error.new(Default::Unsafe)
        end

        ISM::Core::Memory::Secret.load(path: path, size: Integrity::Default::SeedBytes)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def verified
        Security.runAsSuperUser(propagate: true) do
            directory = cache
            path = File.join(directory, @key, Default::ProgramName)
            [File.dirname(path), path, path + Default::Signature].each_with_index do |entry, index|
                info = File.info(path: entry, follow_symlinks: false)
                expected = index.zero? ? info.directory? : info.file?

                unless expected && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                    raise IO::Error.new(Default::Unsafe)
                end
            end

            signature = File.read(path + Default::Signature)
            secret = seed(directory: directory)
            publicKey = Integrity::Signing.publicKey(seed: secret)
            file = File.open(filename: path, mode: "r")

            begin
                unless file.size.in?(Hardening::Default::Header..Hardening::Default::MaxSize)
                    raise IO::Error.new(Default::Unsafe)
                end

                digest = Digest::SHA512.new.update(file).hexfinal

                unless Integrity::Signing.valid?(publicKey: publicKey, message: @key + digest, signature: signature)
                    raise IO::Error.new(Default::Unsafe)
                end

                file.rewind
                {file, digest}
            rescue failure
                file.close
                raise failure
            ensure
                secret.close
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    getter slot : Int32?

    def self.compilerIdentities
        uid, gid = identities(count: Default::CompilerFirst + Default::CompilerSlots)

        Array(Tuple(Int32, Int32)).new(Default::CompilerSlots) do |index|
            offset = Default::CompilerFirst + index

            {uid + offset, gid + offset}
        end
    rescue MissingRange
        [] of Tuple(Int32, Int32)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.capacity(sample : Parallelism::Capacity?)
        unless sample
            return 0
        end

        cores, _, total, available = sample
        reserve = ((total * 15 + 99) // 100).clamp(Parallelism::Default::GiB, 4_i64 * Parallelism::Default::GiB)
        spare = Math.max(0_i64, available - reserve - Default::CompilerMemory)

        Math.min(Math.min(cores - 1, Default::CompilerSlots), (spare // Default::CompilerMemory).to_i).clamp(0, Default::CompilerSlots)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def cached?
        Security.runAsSuperUser(propagate: true) do
            path = File.join(cache, @key)
            info = File.info?(path: path, follow_symlinks: false)

            if info
                unless info.directory? && info.owner_id == "0" && info.permissions.value == 0o700
                    raise IO::Error.new(Default::Unsafe)
                end

                verified.first.close
                true
            else
                false
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.prepareAhead(queue, active, slots)
        if slots.empty? || Ism.buildSettings.filesystemIsolation == Security::Policy::Default::Off ||
           Ism.buildSettings.processIsolation == Security::Policy::Default::Off
            return
        end

        limit = capacity(sample: Parallelism.sample)
        active.reject! { |worker| worker.slot.nil? }

        while active.size < limit && (candidate = queue.shift?)
            slot = slots.each_index.find { |number| active.none? { |worker| worker.slot == number } }.not_nil!

            candidate.start(slot: slot, identity: slots[slot])

            if candidate.slot
                active << candidate
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def start(slot : Int32? = nil, identity : Tuple(Int32, Int32)? = nil)
        if @compiler || cached?
            return
        end

        owner, group = identity || {Security::Default::Id, Security::Default::Id}
        workspace = TaskWorkspace.create(owner: owner, group: group)
        @workspace = workspace
        @slot = slot
        source = Default::Runtime + "\n" + @recipe + "\n" + Default::Entry

        workspace.writeSource(text: source)

        environment = workspace.environment
        environment["HOME"] = workspace.build
        environment["CRYSTAL_CACHE_DIR"] = workspace.compilerCache
        environment["CRYSTAL_WORKERS"] = "1"
        flags = ["build", workspace.source] + Default::CompilerFlags + ["-o", workspace.output]
        utility = TaskWorkspace.cleanupUtility? || raise IO::Error.new(Default::MissingPrivilegesUtility)
        arguments = ["--reuid=#{owner}", "--regid=#{group}", "--clear-groups", "--no-new-privs", "--", Default::Compiler] + flags

        Security.runAsSuperUser(propagate: true) do
            @compiler = ISM::Core::Operation.launch(command: utility, args: arguments, env: environment, clear_env: true,
                                    error: @diagnostics, chdir: workspace.directory)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def ready
        if process = @compiler
            workspace = @workspace.not_nil!
            status = process.wait
            @compiler = nil

            unless status.success?
                raise IO::Error.new(@diagnostics.to_s)
            end

            @slot = nil
            digest = workspace.publish
            validator = TaskProgram.open(name: TaskProgram::Default::Validator)

            Security.runAsSuperUser(propagate: true) do
                frozen = TaskProgram.freeze(name: TaskProgram::Default::Installer, path: workspace.binary,
                                            digest: digest, validator: validator)
                directory = cache
                path = File.join(directory, @key, Default::ProgramName)
                secret = seed(directory: directory)

                begin
                    temporary = File.join(directory, @key + Default::Temporary + Random::Secure.hex(16))
                    staged = File.join(temporary, Default::ProgramName)

                    Dir.mkdir(path: temporary, mode: 0o700)

                    File.open(filename: staged, mode: "w", perm: 0o600) do |output|
                        IO.copy(frozen, output)
                        output.fsync
                    end

                    unless File.open(filename: staged) { |file| Digest::SHA512.new.update(file).hexfinal } == digest
                        raise IO::Error.new(Default::Unsafe)
                    end

                    signature = Integrity::Signing.sign(seed: secret, message: @key + digest)

                    File.write(staged + Default::Signature, signature)
                    File.rename(old_filename: temporary, new_filename: File.dirname(path))
                ensure
                    secret.close

                    if temporary && staged && Dir.exists?(temporary)
                        File.delete?(staged + Default::Signature)
                        File.delete?(staged)
                        Dir.delete(path: temporary)
                    end
                end
            ensure
                frozen.try(&.close)
            end

            close
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        validator.try(&.close)
    end

    def close
        @protectedProgram.try(&.close)
        @protectedProgram = nil

        if process = @compiler
            unless process.terminated?
                process.terminate
            end

            process.wait
            @compiler = nil
        end

        @workspace.try(&.close)
        @slot = nil
        @workspace = nil
    rescue failure
        ISM::Error.propagate(failure)
    end

end
