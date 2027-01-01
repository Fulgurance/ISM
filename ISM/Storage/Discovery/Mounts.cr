module ISM::Storage::Discovery

    alias NativeMount = Core::Linux::Mount
    alias Probe = Core::Linux::VolumeProbe

    # Exercise the same descriptor operations in a private namespace before any disk writes.
    def self.preflight(target)
        Probe.preflight

        NativeMount.transaction(root: target) do
            NativeMount.attach(path: target, kind: "tmpfs", source: "tmpfs") do |id|
                owner = NativeMount::Ownership.new(path: target, namespace: NativeMount.namespace, id: id)

                NativeMount.confirm(owner: owner)
            end
        end

        unless vacant(target: target)
            raise IO::Error.new(Default::MountChanged % target)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.member(uuid, path)
        unless uuid.matches?(Default::FilesystemUuid)
            raise IO::Error.new(Default::MountChanged % path)
        end

        devices = File.join(Default::BtrfsDirectory, uuid, Default::Members)
        entries = Dir.children(dirname: devices)

        unless entries.size == 1
            raise IO::Error.new(Default::MountChanged % path)
        end

        File.read(filename: File.join(devices, entries.first, Default::DeviceFile)).strip
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Btrfs reports a virtual device in mountinfo. Resolve the live filesystem independently.
    private def self.filesystemId(path)
        info = Bytes.new(1024)

        NativeMount.directory(path: path) do |fd|
            unless LibC.deviceControl(fd, Default::BtrfsInfo, info.to_unsafe) == 0
                raise IO::Error.from_errno(Default::MountChanged % path)
            end
        end

        [info[16, 4], info[20, 2], info[22, 2], info[24, 2], info[26, 6]].map(&.hexstring).join('-')
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.devicePath(source, number, kind, path)
        if source.starts_with?(Default::DevicePrefix)
            return source
        end

        unless source.starts_with?(NativeMount::Default::Descriptors + "/") && number.matches?(Default::DeviceNumber)
            raise IO::Error.new(Default::MountChanged % source)
        end

        if kind == Default::Btrfs
            number = member(uuid: filesystemId(path: path), path: path)
        end

        metadata = File.join(Default::BlockDirectory, number, Default::DeviceEvent)
        name = File.read_lines(filename: metadata).find { |entry| entry.starts_with?(Default::DeviceName) }

        unless name
            raise IO::Error.new(Default::MountChanged % source)
        end

        Default::DevicePrefix + name.lchop(Default::DeviceName)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verifyDevice(evidence, kind, number, path)
        unless evidence.kind == kind && !evidence.uuid.empty?
            raise IO::Error.new(Default::MountChanged % path)
        end

        if kind == Default::Btrfs
            unless evidence.uuid.matches?(Default::FilesystemUuid)
                raise IO::Error.new(Default::MountChanged % path)
            end

            unless filesystemId(path: path) == evidence.uuid && member(uuid: evidence.uuid, path: path) == evidence.device
                raise IO::Error.new(Default::MountChanged % path)
            end
        elsif evidence.device != number
            raise IO::Error.new(Default::MountChanged % path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.attach(device, path, kind, uuid, options, mounted)
        flags = options.split(',')
        option = flags.shift

        unless Default::MountOptions.has_key?(kind) && (option == "defaults" || option == Default::MountOptions[kind]) &&
               (flags - Default::MountFlags).empty? && !uuid.empty?
            raise IO::Error.new(Default::MountChanged % path)
        end

        Probe.withDevice(path: device) do |evidence, input|
            unless evidence.kind == kind && evidence.uuid == uuid && evidence.table.empty? && vacant(target: path)
                raise IO::Error.new(Default::MountChanged % path)
            end

            source = File.join(NativeMount::Default::Descriptors, input.fd.to_s)
            space = NativeMount.namespace

            NativeMount.attach(path: path, kind: kind, source: source, options: option, restrictions: flags) do |id|
                mounted << NativeMount::Ownership.new(path: path, namespace: space, id: id)
            end

            owner = mounted.last

            NativeMount.confirm(owner: owner)

            entries = NativeMount.mountInfo.lines.select { |line| line.split[4] == path }

            unless entries.size == 1
                raise IO::Error.new(Default::MountChanged % path)
            end

            fields = entries.first.split
            actual = fields[5].split(',')

            unless fields[3] == "/" && entries.first.partition(" - ")[2].split.first == kind &&
                   actual.includes?("rw") && (flags - actual).empty? &&
                   Probe.capacity(fd: input.fd, path: device) == evidence.capacity
                raise IO::Error.new(Default::MountChanged % path)
            end

            verifyDevice(evidence: evidence, kind: kind, number: fields[2], path: path)
            NativeMount.confirm(owner: owner)
            ISM::Log.event(kind: NativeMount::Default::Event, status: NativeMount::Default::Storage, detail: path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
