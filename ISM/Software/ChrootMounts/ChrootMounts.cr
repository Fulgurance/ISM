module ISM

    class Software

        # Prepare the LFS virtual filesystems for one offline installation.
        class ChrootMounts

            @root : String
            @created = Array(Core::Linux::Mount::Ownership).new
            @@recordsByRoot = Hash(String, Hash(String, String)).new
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

            # Ownership belongs to this coordinator and expires with its namespace.
            def self.readRecords(root : String) : Hash(String, String)
                @@recordsByRoot[root]?.try(&.dup) || Hash(String, String).new
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def saveRecords
                @@recordsByRoot[@root] = @records.dup
            rescue failure
                ISM::Error.propagate(failure)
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

            # Never create a missing child inside the host's bound /dev.
            private def checkDirectory(target : String, path : String)
                if Default::TopLevel.includes?(target) && !File.exists?(path) && !File.symlink?(path)
                    Ism.prepareMountDirectory(root: @root, target: target)
                end

                if !Dir.exists?(path) || File.realpath(path) != path
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reuse only mounts with the recorded identity. Never stack a second mount.
            private def attach(target : String, kind : String, source : String, options = "", restrictions = [] of String)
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
                Ism.authoriseMount(root: @root)

                Core::Security.runAsSuperUser(propagate: true) do
                    space = Core::Linux::Mount.namespace

                    Core::Linux::Mount.attach(path: path, kind: kind, source: source, options: options, restrictions: restrictions) do |id|
                        @created << Core::Linux::Mount::Ownership.new(path: path, namespace: space, id: id)
                    end

                    Core::Linux::Mount.confirm(owner: @created.last)
                end

                guard = snapshot
                entries = guard.mounts.select { |entry| entry.point == path }

                if entries.size != 1
                    raise IO::Error.new(Default::UnsafeTarget % path)
                end

                entry = entries.first

                identity = entry.identity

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
                    attach(target: "dev/shm", kind: "tmpfs", source: "tmpfs", restrictions: Default::Restricted)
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

                if File.exists?(directory)
                    info = File.info(path: directory, follow_symlinks: false)

                    if !info.directory? || info.owner_id != "0" || info.permissions.value != Default::SharedPermissions || !info.flags.sticky?
                        raise IO::Error.new(Default::UnsafeTarget % directory)
                    end
                else
                    Ism.prepareMountDirectory(root: @root, target: Default::SharedMemory)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Isolate the dev bind before mounting its children to avoid propagation back to the host.
            def prepare
                attach(target: "dev", kind: "bind", source: "/dev")
                attach(target: "dev/pts", kind: "devpts", source: "devpts", options: Core::Linux::Mount::Default::Options["devpts"])
                attach(target: "proc", kind: "proc", source: "proc")
                attach(target: "sys", kind: "sysfs", source: "sysfs")
                attach(target: "run", kind: "tmpfs", source: "tmpfs", restrictions: Default::Restricted)
                saveRecords
                if !snapshot.allowsMetadata?(path: File.join(@root, "run"))
                    raise IO::Error.new(Default::UnsafeTarget % File.join(@root, "run"))
                end

                prepareSharedMemory
                saveRecords
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # The child namespace discards all phase-local mounts together, including on failure.
            def self.withPhase(root, &)
                if root == "/" || readRecords(root: root).empty?
                    return yield
                end

                Ism.authoriseMount(root: root)
                new(root: root).checkTargets

                Core::Linux::Mount.isolated do
                    Core::Security.runAsSuperUser(propagate: true) do
                        Default::Fresh.each do |target, kind|
                            path = File.join(root, target)

                            if target == "dev/shm" && File.symlink?(path)
                                unless File.expand_path(File.readlink(path), "/dev") == "/run/shm"
                                    raise IO::Error.new(Default::UnsafeTarget % path)
                                end

                                Core::Linux::Filesystem.createMountDirectory(path: File.join(root, Default::SharedMemory), mode: Default::SharedMode)
                                next
                            end

                            options = Core::Linux::Mount::Default::Options[kind]? || ""
                            restrictions = kind == "tmpfs" ? Default::Restricted : [] of String

                            Core::Linux::Mount.attach(path: path, kind: kind, source: kind, options: options, restrictions: restrictions) do |id|
                                owner = Core::Linux::Mount::Ownership.new(path: path, namespace: Core::Linux::Mount.namespace, id: id)

                                Core::Linux::Mount.confirm(owner: owner)
                            end
                        end
                    end

                    yield
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            # On failure, unwind children first. Leave pre-existing or replaced mounts untouched.
            def rollback
                Core::Security.runAsSuperUser(propagate: true) do
                    Core::Linux::Mount.rollback(mounts: @created)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
