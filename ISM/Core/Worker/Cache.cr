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
            secret = Random::Secure.random_bytes(Integrity::Default::SeedBytes)

            begin
                File.open(path, "w", 0o600) { |file| file.write(secret) }
            ensure
                secret.fill(0_u8)
            end
        end

        info = File.info(path: path, follow_symlinks: false)

        unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o077).zero? && info.size == Integrity::Default::SeedBytes
            raise IO::Error.new(Default::Unsafe)
        end

        File.read(path).to_slice.dup
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def verified
        Security.runAsSuperUser(propagate: true) do
            directory = cache
            path = File.join(directory, @key)
            signature = File.read(path + Default::Signature)
            secret = seed(directory: directory)
            publicKey = Integrity::Signing.publicKey(seed: secret)
            file = File.open(path, "r")

            begin
                digest = Digest::SHA512.new.update(file).hexfinal

                unless Integrity::Signing.valid?(publicKey: publicKey, message: @key + digest, signature: signature)
                    raise IO::Error.new(Default::Unsafe)
                end

                file.rewind
                file
            rescue failure
                file.close
                raise failure
            ensure
                secret.fill(0_u8)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def start
        if @compiler || Security.runAsSuperUser(propagate: true) { File.file?(File.join(cache, @key + Default::Signature)) }
            return
        end

        workspace = TaskWorkspace.create
        @workspace = workspace

        source = @inventory ? Default::Inventory : Default::Runtime + "\n" + @recipe + "\n" + Default::Entry

        workspace.writeSource(text: source)

        environment = workspace.environment
        environment["HOME"] = workspace.build
        environment["CRYSTAL_CACHE_DIR"] = workspace.compilerCache
        environment["CRYSTAL_WORKERS"] = "1"
        flags = ["build", workspace.source, "--no-color", "-o", workspace.output]

        if @inventory
            flags.concat(["-Dpreview_mt", "-Dexecution_context"])
        end


        @compiler = Process.new(command: Default::Compiler, args: flags,
                                env: environment, clear_env: true, error: @diagnostics, chdir: workspace.directory)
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

            digest = workspace.publish

            Security.runAsSuperUser(propagate: true) do
                directory = cache
                path = File.join(directory, @key)
                secret = seed(directory: directory)

                begin
                    staged = path + Default::Temporary

                    File.copy(src: workspace.binary, dst: staged)
                    File.chmod(path: staged, permissions: 0o600)

                    unless File.open(filename: staged) { |file| Digest::SHA512.new.update(file).hexfinal } == digest
                        raise IO::Error.new(Default::Unsafe)
                    end

                    signature = Integrity::Signing.sign(seed: secret, message: @key + digest)

                    File.write(staged + Default::Signature, signature)
                    File.rename(old_filename: staged, new_filename: path)
                    File.rename(old_filename: staged + Default::Signature, new_filename: path + Default::Signature)
                ensure
                    secret.fill(0_u8)
                end
            end

            close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def close
        if process = @compiler
            unless process.terminated?
                process.terminate
            end

            process.wait
            @compiler = nil
        end

        @workspace.try(&.close)
        @workspace = nil
    rescue failure
        ISM::Error.propagate(failure)
    end

end
