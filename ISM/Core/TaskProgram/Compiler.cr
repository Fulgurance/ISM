module ISM::Core::TaskProgram

    @@compiling = false

    def self.compiling?
        @@compiling
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Never compile a privileged task from a port, a working directory or an installer cache.
    private def self.inspectSource(path : String, directory : Bool)
        info = File.info(path: path, follow_symlinks: false)

        unless info.owner_id == "0" && (info.permissions.value & 0o022).zero? && (directory ? info.directory? : info.file?)
            raise IO::Error.new(Default::Mismatch)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verifySources
        root = Default::Root
        directory = root

        until directory == "/"
            inspectSource(path: directory, directory: true)
            directory = File.dirname(directory)
        end

        paths = ["CoreLibraries.cr"]
        queue = %w(ISM LibC LibCrypto Exception)

        until queue.empty?
            relative = queue.pop
            path = File.join(root, relative)

            inspectSource(path: path, directory: true)

            Dir.each_child(path) do |name|
                child = File.join(relative, name)
                info = File.info(path: File.join(root, child), follow_symlinks: false)

                if info.directory?
                    queue << child
                elsif info.symlink?
                    raise IO::Error.new(Default::Mismatch)
                elsif name.ends_with?(".cr")
                    paths << child
                end
            end
        end

        digest = Digest::SHA512.new

        paths.sort!.each do |relative|
            path = File.join(root, relative)

            inspectSource(path: path, directory: false)
            digest.update(relative.to_json)
            File.open(filename: path) { |input| digest.update(Digest::SHA512.new.update(input).final) }
        end

        unless digest.hexfinal == manifest
            raise IO::Error.new(Default::Mismatch)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.compilerAccount
        offset = Worker::Default::CompilerFirst + Worker::Default::CompilerSlots
        uid, gid = Worker.identities(count: offset + 1)

        {uid + offset, gid + offset}
    rescue Worker::MissingRange
        raise IO::Error.new(Default::Missing)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.flags(name)
        Default::Flags + Default::Options.fetch(name, [] of String)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # The candidate is read only through stdin. The helper cannot reach the host cache.
    def self.validateBinary(input, validator : File)
        slot = Worker::Default::CompilerFirst + Worker::Default::CompilerSlots + 1
        uid, gid = Worker.identities(count: slot + 1)
        utility = TaskWorkspace.cleanupUtility? || raise IO::Error.new(Worker::Default::MissingPrivilegesUtility)
        arguments = ["--reuid=#{uid + slot}", "--regid=#{gid + slot}", "--clear-groups", "--no-new-privs",
                     "--", Worker::Default::Launcher] + Worker::Default::InventoryLaunch + [validator.fd.to_s, Worker::Default::Program]

        Worker::Default::Libraries.each do |directory|
            if Dir.exists?(directory)
                arguments.concat(["--ro-bind", directory, directory])
            end
        end

        arguments.concat(["--", Worker::Default::Program])
        validator.close_on_exec = false

        status = Security.runAsSuperUser(propagate: true) do
            Operation.launch(command: utility, args: arguments, input: input, clear_env: true, chdir: "/").wait
        end

        unless status.success?
            raise IO::Error.new(Default::ValidationFailed)
        end

        input.rewind
    rescue Worker::MissingRange
        raise IO::Error.new(Default::Missing)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        validator.close_on_exec = true
    end

    def self.freeze(name, path, digest, validator)
        frozen = File.open(filename: path) do |input|
            protect(name: name, input: input, expected: digest)
        end

        if name == Default::Validator
            Hardening.validate(input: frozen)
        else
            validateBinary(input: frozen, validator: validator.not_nil!)
        end

        frozen
    rescue failure
        frozen.try(&.close)
        ISM::Error.propagate(failure)
    end

    private def self.compile(name, key, validator, &)
        source = File.join(Default::Root, "ISM/Core", Default::Sources[name])
        owner, group = compilerAccount
        utility = TaskWorkspace.cleanupUtility? || raise IO::Error.new(Worker::Default::MissingPrivilegesUtility)
        workspace = TaskWorkspace.create(owner: owner, group: group)

        begin
            workspace.writeSource(text: key)

            environment = TaskWorkspace::Default::Environment.merge({"HOME" => workspace.build,
                "CRYSTAL_CACHE_DIR" => workspace.compilerCache, "TMPDIR" => workspace.build,
                "CRYSTAL_WORKERS" => "1", "LC_ALL" => "C"})
            arguments = ["--reuid=#{owner}", "--regid=#{group}", "--clear-groups", "--no-new-privs", "--",
                         Worker::Default::Compiler, "build", source] + flags(name: name) + ["-o", workspace.output]
            diagnostics = IO::Memory.new
            @@compiling = true

            compiler = Security.runAsSuperUser(propagate: true) do
                ISM::Core::Operation.launch(command: utility, args: arguments, env: environment, clear_env: true,
                            error: diagnostics, chdir: workspace.directory)
            end

            unless compiler.wait.success?
                raise IO::Error.new((Default::CompilerFailed % name) + "\n" + diagnostics.to_s)
            end

            digest = workspace.publish

            Security.runAsSuperUser(propagate: true) do
                frozen = freeze(name: name, path: workspace.binary, digest: digest, validator: validator)

                verifySources

                unless identity(name: name) == key
                    raise IO::Error.new(Default::Invalid)
                end

                yield frozen, digest
            ensure
                frozen.try(&.close)
            end
        ensure
            @@compiling = false

            workspace.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
