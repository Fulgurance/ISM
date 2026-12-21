module ISM

    class Software

        # Prepare the LFS virtual filesystems for one offline installation.
        class ChrootMounts

            module Default
                Mount = "/usr/bin/mount"
                Unmount = "/usr/bin/umount"
                Install = "/usr/bin/install"
                Targets = {"dev", "dev/pts", "proc", "sys", "run", "dev/shm"}
                TopLevel = {"dev", "proc", "sys", "run"}
                UnsafeTarget = "Unexpected chroot mount or unsafe directory at %s."
                MountFailure = "Could not prepare %s (%s). %s"
                RollbackFailure = "Could not undo the mount at %s. %s"
                UnsafeRecord = "Cannot trust the chroot mount record at %s."
                RecordName = "chroot-%s.inf"
                CurrentDirectory = -100
                NoFollow = 0x100
                UniqueMountId = 0x4000_u32
                CreateOnly = 1
                RuntimeAttribute = "user.ism.runtime"
                TokenBytes = 32
            end

            @root : String
            @created = Array(Tuple(String, String)).new
            @records = Hash(String, String).new

            def initialize(root : String)
                @root = ISM::Error.guard { File.realpath(root) }

                ISM::Error.guard do
                    if @root == "/"
                        raise ArgumentError.new(Software::Default::ChrootOwnershipRequiresOfflineRoot)
                    end
                end
            end

            # Linux 6.8 introduced an identifier that is never recycled during the same boot.
            def self.uniqueId(path : String) : UInt64?
                result = LibC.mountInformation(Default::CurrentDirectory, path, Default::NoFollow,
                                               Default::UniqueMountId, out info)
                if result == 0 && (info.mask & Default::UniqueMountId) != 0
                    return info.mountId
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # On older kernels, mark only a newly created runtime tmpfs. Never mark a foreign mount.
            private def markRuntime(path : String)
                token = Random::Secure.random_bytes(Default::TokenBytes)

                result = Core::Security.runAsSuperUser do
                    LibC.createMountAttribute(path, Default::RuntimeAttribute, token.to_unsafe,
                                              token.size, Default::CreateOnly)
                end
                if result != 0
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.runtimeToken(path : String) : String?
                token = Bytes.new(Default::TokenBytes)
                length = LibC.readMountAttribute(path, Default::RuntimeAttribute, token.to_unsafe, token.size)

                if length == token.size
                    return token.hexstring
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep records on the host beside the operation locks, outside the installation tree.
            def self.recordPath(root : String) : String
                directory = Core::OperationGuard::Default::Directory
                filename = Default::RecordName % Digest::SHA256.hexdigest(root)
                return File.join(directory, filename)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.privateRecord?(info : File::Info) : Bool
                return info.owner_id == "0" && (info.permissions.to_i & 0o077).zero?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Read a root-owned snapshot shared by successive generated installation tasks.
            def self.readRecords(root : String) : Hash(String, String)
                records = Hash(String, String).new
                path = recordPath(root: root)

                Core::Security.runAsSuperUser do
                    directory = File.info?(File.dirname(path), follow_symlinks: false)

                    if directory && directory.directory? && privateRecord?(info: directory)
                        info = File.info?(path, follow_symlinks: false)

                        if info && info.file? && privateRecord?(info: info)
                            File.each_line(path) do |line|
                                target, separator, value = line.strip.partition(": ")

                                if !separator.empty? && Default::Targets.includes?(target)
                                    records[target] = value
                                end
                            end
                        end
                    end
                end
                return records
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Publish one complete snapshot so an interrupted write cannot authorise a partial record.
            private def saveRecords
                path = ChrootMounts.recordPath(root: @root)
                directory = File.dirname(path)

                failure = Core::Security.runAsSuperUser do
                    begin
                        writeRecords(directory: directory, path: path)
                        nil
                    rescue exception
                        exception
                    end
                end

                if failure
                    raise failure
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def writeRecords(directory : String, path : String)
                info = File.info(directory, follow_symlinks: false)

                if !info.directory? || !ChrootMounts.privateRecord?(info: info)
                    raise IO::Error.new(Default::UnsafeRecord % path)
                end
                temporary = File.tempfile(dir: directory)

                begin
                    temporary.puts "MOUNTS"
                    @records.each do |target, identity|
                        temporary.puts "    #{target}: #{identity}"
                    end
                    temporary.close
                    File.rename(temporary.path, path)
                ensure
                    temporary.close
                    File.delete?(temporary.path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def snapshot : SecurityMetadata::MountGuard
                return SecurityMetadata::MountGuard.new(root: @root, reportSkippedMounts: false)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reject existing foreign mounts before ownership setup, including mounts hidden by a bind.
            def checkTargets
                @records = ChrootMounts.readRecords(root: @root)
                guard = snapshot

                Default::TopLevel.each do |target|
                    path = File.join(@root, target)

                    if File.symlink?(path) || (File.exists?(path) && !Dir.exists?(path))
                        raise IO::Error.new(Default::UnsafeTarget % path)
                    end

                    guard.mounts.each do |entry|
                        if entry.point == path || entry.point.starts_with?("#{path}/")
                            relative = entry.point.lchop("#{@root}/")

                            if @records[relative]? != entry.identity || entry.readOnly ||
                               guard.mounts.count { |other| other.point == entry.point } != 1 ||
                               (relative == "run" && !guard.allowsMetadata?(path: path))
                                raise IO::Error.new(Default::UnsafeTarget % entry.point)
                            end
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Supply literal arguments to the host tools, including roots containing spaces.
            private def execute(program : String, arguments : Array(String))
                errors = IO::Memory.new
                status = Ism.runSystemCommand(executable: program, arguments: arguments, error: errors)

                if !status.success?
                    raise IO::Error.new(Default::MountFailure % {arguments.last, status, errors.to_s.strip})
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Never create a missing child inside the host's bound /dev.
            private def checkDirectory(target : String, path : String)
                if Default::TopLevel.includes?(target) && !File.exists?(path) && !File.symlink?(path)
                    execute(program: Default::Install, arguments: ["-d", "-m", "0755", path])
                end

                if !Dir.exists?(path) || File.realpath(path) != path
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reuse only mounts with the recorded identity. Never stack a second mount.
            private def attach(target : String, arguments : Array(String))
                path = File.join(@root, target)
                checkDirectory(target: target, path: path)
                previous = snapshot.mounts.select { |entry| entry.point == path }

                if !previous.empty?
                    if previous.size != 1 || previous.first.identity != @records[target]? || previous.first.readOnly
                        raise IO::Error.new(Default::UnsafeTarget % path)
                    end
                    return
                end

                Core::Notification.mountChrootPath(path: "/#{target}")
                execute(program: Default::Mount, arguments: arguments + [path])
                guard = snapshot
                entries = guard.mounts.select { |entry| entry.point == path }

                if entries.size != 1
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end

                entry = entries.first

                if target == "run" && !ChrootMounts.uniqueId(path: path)
                    if entry.type != "tmpfs" || entry.source != arguments.last || entry.root != "/" ||
                       guard.mounts.count { |mount| mount.device == entry.device } != 1
                        raise IO::Error.new(Default::UnsafeTarget % path)
                    end

                    begin
                        markRuntime(path: path)
                    rescue exception
                        execute(program: Default::Unmount, arguments: [path])
                        raise exception
                    end
                end

                identity = entry.identity
                @created << {path, identity}
                if entry.readOnly || (target == "run" && !guard.verifiedRuntime?(point: path, identity: identity))
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end

                @records[target] = identity
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # LFS uses a separate shared memory tmpfs unless /dev/shm points into /run.
            private def prepareSharedMemory
                path = File.join(@root, "dev/shm")

                if !File.symlink?(path)
                    attach(target: "dev/shm", arguments: ["-t", "tmpfs", "-o", "nosuid,nodev", "tmpfs"])
                    return
                end

                destination = File.expand_path(File.readlink(path), "/dev")

                if destination != "/run/shm"
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end

                directory = File.join(@root, "run/shm")

                if File.symlink?(directory) || !snapshot.allowsMetadata?(path: directory)
                    raise IO::Error.new(Default::UnsafeTarget % directory)
                end

                execute(program: Default::Install, arguments: ["-d", "-m", "1777", directory])
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Isolate the dev bind before mounting its children to avoid propagation back to the host.
            def prepare
                attach(target: "dev", arguments: ["--bind", "/dev"])
                execute(program: Default::Mount, arguments: ["--make-private", File.join(@root, "dev")])
                attach(target: "dev/pts", arguments: ["-t", "devpts", "-o", "gid=5,mode=0620", "devpts"])
                attach(target: "proc", arguments: ["-t", "proc", "proc"])
                attach(target: "sys", arguments: ["-t", "sysfs", "sysfs"])
                attach(target: "run", arguments: ["-t", "tmpfs", "tmpfs"])
                saveRecords
                if !snapshot.allowsMetadata?(path: File.join(@root, "run"))
                    raise IO::Error.new(Default::UnsafeTarget % File.join(@root, "run"))
                end

                prepareSharedMemory
                saveRecords
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # On failure, unwind children first. Leave pre-existing or replaced mounts untouched.
            def rollback
                @created.reverse_each do |path, identity|
                    begin
                        entries = snapshot.mounts.select { |entry| entry.point == path }

                        if entries.size == 1 && entries.first.identity == identity
                            execute(program: Default::Unmount, arguments: [path])
                        end
                    rescue exception
                        Core::Notification.runningSubProcess(Default::RollbackFailure % {path, exception.message})
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
