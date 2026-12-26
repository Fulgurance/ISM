module ISM
    module Storage
        module Target
            def self.protected?(info)
                info.directory? && info.owner_id == Default::RootId && (info.permissions.value & Default::SharedWrite).zero?
            rescue failure
                ISM::Error.propagate(failure)
            end

            # The root sweep skips separate filesystems. Return only their mount roots to root.
            def self.finishBootstrap(root, guard)
                unless Registry.read(target: root, name: Default::Layers)
                    return
                end

                Registry.verify(target: root)
                active = Registry.read(target: root, name: Default::ActiveFile) || raise ArgumentError.new(Default::MissingRegistration)
                service = Core::Security::Default::Id.to_s

                active.each do |point, identity|
                    fs = Array(String).from_json(identity).first

                    if point == "/" || !Default::Create.any? { |kind| kind.downcase == fs }
                        next
                    end

                    destination = File.join(root, point)

                    unless File.realpath(destination) == destination && guard.allowsMetadata?(path: destination)
                        raise ArgumentError.new(Default::Unsafe)
                    end

                    info = File.info(path: destination, follow_symlinks: false)

                    if info.owner_id == service && info.group_id == service
                        File.chown(path: destination, uid: 0, gid: 0, follow_symlinks: false)
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.parent
                info = File.info(path: Default::Parent, follow_symlinks: false)

                unless protected?(info: info)
                    View.directory(path: Default::Parent, info: info, parent: true)
                    raise ArgumentError.new(Default::ParentError)
                end

                info
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.inspectAccess(path, info)
                unless info.directory? && (info.owner_id == Default::RootId || info.owner_id == Ism.storageCaller || info.owner_id == Core::Security::Default::Id.to_s) && !Discovery.mounted(target: path)
                    raise ArgumentError.new(Default::Restricted)
                end

                unless info.flags.none?
                    raise ArgumentError.new(Default::CustomAccess)
                end

                unless Dir.empty?(path: path)
                    raise ArgumentError.new(Default::Restricted)
                end

                Default::Attributes.each do |name|
                    length = LibC.readMountAttribute(path: path, name: name, value: Pointer(UInt8).null, size: 0)

                    unless length.negative? && Errno.value.in?(Errno::ENODATA, Errno::EOPNOTSUPP)
                        raise ArgumentError.new(Default::CustomAccess)
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.prepare(path : String) : Bool
                unless Default::Child.matches?(path)
                    raise ArgumentError.new(Default::Restricted)
                end

                if Registry.read(target: path, name: Default::Journal) || Registry.read(target: path, name: Default::PendingFile)
                    return true
                end

                if Discovery.mounted(target: path)
                    return true
                end

                container = parent
                before = File.info?(path: path, follow_symlinks: false)

                if before
                    unless before.directory?
                        raise ArgumentError.new(Default::Unsafe)
                    end

                    if protected?(info: before)
                        return true
                    end

                    Core::Security.runAsSuperUser(propagate: true) do
                        inspectAccess(path: path, info: before)
                    end
                end

                unless STDIN.tty? && STDOUT.tty?
                    raise ArgumentError.new(Default::TerminalRequired)
                end

                View.directory(path: path, info: before)

                unless Ism.getUserAgreement
                    return false
                end

                Core::Security.runAsSuperUser(propagate: true) do
                    apply(path: path, container: container, before: before)
                end

                true
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.apply(path, container, before)
                unless Default::Child.matches?(path) && parent.same_file?(container) && !Discovery.mounted(target: path)
                    raise ArgumentError.new(Default::CheckFailed)
                end

                unless before
                    Dir.mkdir(path: path, mode: Default::PrivateMode)
                end

                fd = LibC.open(path, Default::DirectoryFlags)

                if fd.negative?
                    raise ArgumentError.new(Default::CheckFailed)
                end

                directory = IO::FileDescriptor.new(fd: fd)

                begin
                    info = directory.info

                    if before && (!info.same_file?(before) || info.owner_id != before.owner_id || info.group_id != before.group_id || info.permissions != before.permissions)
                        raise ArgumentError.new(Default::CheckFailed)
                    end

                    inspectAccess(path: path, info: info)

                    unless File.info(path: path, follow_symlinks: false).same_file?(info)
                        raise ArgumentError.new(Default::CheckFailed)
                    end

                    if LibC.fchown(fd: fd, owner: 0, group: 0).negative?
                        raise IO::Error.from_errno(Default::CheckFailed)
                    end

                    if LibC.fchmod(fd: fd, mode: Default::Mode).negative?
                        raise IO::Error.from_errno(Default::CheckFailed)
                    end

                    final = directory.info

                    unless protected?(info: final) && final.group_id == Default::RootId && final.permissions.value == Default::Mode &&
                           File.info(path: path, follow_symlinks: false).same_file?(final) && Discovery.vacant(target: path)
                        raise ArgumentError.new(Default::CheckFailed)
                    end
                ensure
                    directory.close
                end
            rescue failure
                ISM::Error.propagate(failure)
            end
        end
    end
end
