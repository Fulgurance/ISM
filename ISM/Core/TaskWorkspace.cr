module ISM
    module Core
        # The host operation lock serializes creation, execution and recovery.
        # Keep privileged files outside both the target and the compiler's writable directory.
        class TaskWorkspace
            module Default
                Base = "/var/lib/ism-tasks"
                Job = /\Atask-[0-9a-f]{32}\z/
                Build = "build"
                Execution = "execution"
                Compiler = "/usr/bin/crystal"
                SetPrivileges = {"/usr/bin/setpriv", "/usr/sbin/setpriv"}
                Remove = "/usr/bin/rm"
                Cache = "compiler-cache"
                Environment = {"PATH" => "/usr/bin:/usr/sbin:/bin:/sbin", "HOME" => "/var/lib/ism"}
            end

            def self.cleanupUtility? : String?
                Default::SetPrivileges.find { |path| File.file?(path) && File::Info.executable?(path) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            getter directory : String

            private def initialize(@directory)
            end

            protected def self.trustedDirectory(path : String)
                info = File.info(path, follow_symlinks: false)

                unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                    raise IO::Error.new("Unsafe task directory #{path}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Called only with the exclusive operation lock, inherited by the task.
            def self.recover
                base = Default::Base

                unless File.info?(base, follow_symlinks: false)
                    return
                end
                verifyBase
                Dir.each_child(base) do |name|
                    unless Default::Job.matches?(name)
                        next
                    end
                    new(File.join(base, name)).remove
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.verifyBase
                path = Default::Base

                until path == "/"
                    trustedDirectory(path)
                    path = File.dirname(path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.create
                Security.runAsSuperUser(propagate: true) do
                    base = Default::Base

                    unless File.info?(base, follow_symlinks: false)
                        trustedDirectory(File.dirname(File.dirname(base)))
                        trustedDirectory(File.dirname(base))
                        Dir.mkdir(base, 0o711)
                        File.chmod(base, 0o711)
                    end
                    verifyBase
                    path = File.join(base, "task-#{Random::Secure.hex(16)}")
                    Dir.mkdir(path, 0o700)
                    workspace = new(path)

                    begin
                        File.chmod(path, 0o711)
                        Dir.mkdir(workspace.execution, 0o700)
                        Dir.mkdir(workspace.build, 0o700)
                        File.chown(workspace.build, Security::Default::Id, Security::Default::Id)
                        workspace
                    rescue exception
                        workspace.remove
                        raise exception
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def build
                File.join(@directory, Default::Build)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def compilerCache
                File.join(build, Default::Cache)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def execution
                File.join(@directory, Default::Execution)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def source
                File.join(@directory, "#{Filename::Task}.cr")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def output
                File.join(build, Filename::Task)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def binary
                File.join(execution, Filename::Task)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def createFile(path : String, &)
                flags = LibC::O_CREAT | LibC::O_EXCL | LibC::O_WRONLY | LibC::O_CLOEXEC | LibC::O_NOFOLLOW
                fd = LibC.open(path, flags, 0o600)

                if fd < 0
                    raise RuntimeError.from_errno("Cannot create protected task file")
                end
                file = IO::FileDescriptor.new(fd)

                begin
                    yield file
                ensure
                    file.close
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Only the service group needs read access, and only until compilation ends.
            def writeSource(text : String)
                Security.runAsSuperUser(propagate: true) do
                    createFile(source) { |file| file.print(text) }
                    File.chown(source, 0, Security::Default::Id)
                    File.chmod(source, 0o640)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def attributes(path : String, immutable : Bool)
                diagnostics = IO::Memory.new
                status = Process.run(Security::Default::AttributeCommand, [immutable ? "+i" : "-i", path],
                                     env: {"LC_ALL" => "C"}, clear_env: true, error: diagnostics)
                if status.success?
                    return
                end
                message = diagnostics.to_s.strip

                if status.exit_code? == ExitCode::Chattr::ExecutionFailure
                    match = Security::Default::UnsupportedAttribute.match(message)

                    if match && match[1] == path
                        return
                    end
                end
                raise IO::Error.new("Cannot change task protection for #{path} (#{status}): #{message}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def verify(file : IO::FileDescriptor, owner : Int32)
                if LibC.fstat(file.fd, out info) < 0
                    raise RuntimeError.from_errno("Cannot inspect generated task")
                end
                unless (info.st_mode & LibC::S_IFMT) == LibC::S_IFREG && info.st_uid == owner &&
                       info.st_nlink == 1 && info.st_size > 0 && (info.st_mode & 0o6122) == 0o100
                    raise IO::Error.new("Unsafe generated task executable")
                end
                signature = Bytes.new(4)
                file.read_fully(signature)
                unless signature == "\u007fELF".to_slice
                    raise IO::Error.new("Expected an ELF task executable")
                end
                file.rewind
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Pin the compiler output before gaining privileges. Never make that inode privileged.
            def publish
                fd = LibC.open(output, LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC)

                if fd < 0
                    raise RuntimeError.from_errno("Cannot open compiled installation task")
                end
                input = IO::FileDescriptor.new(fd)

                begin
                    verify(input, Security::Default::Id)
                    digest = Digest::SHA512.new.update(input).hexfinal
                    input.rewind
                    Security.runAsSuperUser(propagate: true) do
                        File.chmod(source, 0o600)
                        File.chown(source, 0, 0)
                        createFile(binary) { |file| IO.copy(input, file) }
                        File.chown(binary, 0, 0)
                        File.chmod(binary, 0o700)
                        attributes(source, true)
                        attributes(binary, true)
                    end
                    digest
                ensure
                    input.close
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def launch(digest : String, stream : IO::FileDescriptor, control : UNIXSocket)
                Security.runAsSuperUser(propagate: true) do
                    File.open(binary, "r") do |file|
                        verify(file, 0)
                        unless file.info.permissions.value == 0o700 && file.info.group_id == "0" &&
                               Digest::SHA512.new.update(file).hexfinal == digest
                            raise IO::Error.new("Published task failed verification")
                        end
                        # The child resolves this open descriptor before close-on-exec.
                        env = environment
                        env[TaskChannel::Descriptor] = control.fd.to_s
                        control.close_on_exec = false
                        begin
                            Process.new("/proc/self/fd/#{file.fd}", env: env, clear_env: true,
                                        input: Process::Redirect::Pipe, output: stream, error: stream, chdir: "/")
                        ensure
                            control.close
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def environment
                env = Default::Environment.dup
                %w(TERM COLORTERM LANG LC_ALL LC_CTYPE NO_COLOR COLUMNS LINES).each do |key|
                    ENV[key]?.try { |value| env[key] = value }
                end
                env
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def close
                Security.runAsSuperUser(propagate: true) { remove }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def eraseProtected(path : String)
                if info = File.info?(path, follow_symlinks: false)
                    unless info.file? && info.owner_id == "0"
                        raise IO::Error.new("Unexpected task file #{path}")
                    end
                    attributes(path, false)
                    File.delete(path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Never recurse as root into compiler-controlled directories or follow links.
            protected def remove
                unless File.info?(@directory, follow_symlinks: false)
                    return
                end
                TaskWorkspace.trustedDirectory(@directory)
                if File.info?(execution, follow_symlinks: false)
                    TaskWorkspace.trustedDirectory(execution)
                    eraseProtected(binary)
                    Dir.delete(execution)
                end
                eraseProtected(source)
                if info = File.info?(build, follow_symlinks: false)
                    unless info.directory?
                        raise IO::Error.new("Invalid compiler directory")
                    end
                    # A compiler can leave nested directories. Only the build account
                    # may traverse them, including during recovery after a crash.
                    if info.owner_id == Security::Default::Id.to_s
                        utility = TaskWorkspace.cleanupUtility? || raise IO::Error.new("Cannot clean compiler directory without setpriv.")
                        id = Security::Default::Id
                        entries = Dir.children(build).map { |entry| File.join(build, entry) }

                        entries.each_slice(64) do |batch|
                            arguments = ["--clear-groups", "--reuid=#{id}", "--regid=#{id}", "--no-new-privs",
                                         Default::Remove, "-rf", "--one-file-system", "--"] + batch
                            status = Process.run(utility, arguments, env: Default::Environment, clear_env: true)

                            unless status.success?
                                raise IO::Error.new("Cannot clean compiler directory")
                            end
                        end
                    end
                    Dir.delete(build)
                end
                Dir.delete(@directory)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
