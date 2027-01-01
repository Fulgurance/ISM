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

    private def self.validateBinary(path)
        text = IO::Memory.new
        status = Process.run(command: Default::Inspect, args: ["-Whld", path], env: {"LC_ALL" => "C"},
                             clear_env: true, chdir: "/", output: text)
        headers = text.to_s

        unless status.success? && headers.matches?(/Type:\s+DYN/) && headers.includes?("GNU_RELRO") &&
               headers.includes?("BIND_NOW") && headers.matches?(/GNU_STACK.* RW /) && !headers.matches?(/LOAD.* RWE /)
            raise IO::Error.new(Default::Hardening)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.compile(name, key, &)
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
                Process.new(command: utility, args: arguments, env: environment, clear_env: true,
                            error: diagnostics, chdir: workspace.directory)
            end

            unless compiler.wait.success?
                raise IO::Error.new((Default::CompilerFailed % name) + "\n" + diagnostics.to_s)
            end

            digest = workspace.publish

            Security.runAsSuperUser(propagate: true) do
                validateBinary(path: workspace.binary)
                verifySources

                unless identity(name: name) == key
                    raise IO::Error.new(Default::Invalid)
                end

                yield workspace.binary, digest
            end
        ensure
            @@compiling = false

            workspace.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
