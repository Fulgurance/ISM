module ISM
    module Storage
        module Discovery
            def self.tool(name : String)
                Default::Environment["PATH"].split(':').each do |dir|
                    path = File.join(dir, name)

                    if File.file?(path) && File::Info.executable?(path)
                        return path
                    end
                end

                raise ArgumentError.new("Missing storage tool #{name}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.run(name : String, args : Array(String), input = "")
                result = IO::Memory.new
                errors = IO::Memory.new

                if input.is_a?(Bytes)
                    reader, writer = IO.pipe

                    begin
                        if input.size > Core::Terminal::Default::SecretLimit || LibC.write(writer.fd, input.to_unsafe, input.size) != input.size
                            raise IO::Error.new(Core::Terminal::Default::BadInput)
                        end
                    ensure
                        writer.close
                    end
                end

                status = ISM::Log.run(storage: true, chdir: "/", command: tool(name: name), args: args, input: reader || IO::Memory.new(input), output: result, error: errors, env: Default::Environment, clear_env: true)
                details = String.new

                unless errors.empty? || name == "cryptsetup"
                    details = errors.to_s.lines.map { |line| ISM::Log::Session.safe(text: line) }.join("\n").strip

                    if status.success?
                        ISM::Log.current.try &.commandOutput(text: details)
                    elsif name == Default::PartitionTool && status.exit_code == 1 && errors.to_s.chomp == Default::LockRefusal % args.last
                        ISM::Log.current.try &.commandOutput(text: details)
                        raise DiskLocked.new(device: args.last)
                    else
                        ISM::Log.current.try &.diagnostic(report: details)
                    end
                end

                unless status.success?
                    reason = "#{name} failed (#{status})"

                    unless details.empty?
                        reason += " " + details.lines.first[0, 240]
                    end

                    raise IO::Error.new(message: reason)
                end

                result.to_s
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                reader.try(&.close)
            end

            def self.inventory
                text = Core::Security.runAsSuperUser(propagate: true) do
                    run(name: "lsblk", args: %w(--json --tree --bytes --output NAME,PATH,TYPE,SIZE,MODEL,SERIAL,WWN,RO,MAJ:MIN,UUID,PARTUUID,FSTYPE,MOUNTPOINTS,PTTYPE,PTUUID,START))
                end

                devices = JSON.parse(text)["blockdevices"].as_a

                devices.each do |device|
                    serial = "/sys/dev/block/#{device["maj:min"]}/serial"

                    if device["serial"].to_s.empty? && File.file?(serial)
                        device.as_h["serial"] = JSON::Any.new(File.read(serial).strip)
                    end
                end

                devices.select do |item|
                    item["type"].as_s == "disk" && item["size"].as_i64 > 0 && !item["path"].as_s.starts_with?("/dev/zram")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.nodes(item : JSON::Any) : Array(JSON::Any)
                list = [item]

                item["children"]?.try &.as_a.each do |child|
                    list.concat(nodes(item: child))
                end

                list
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.identity(item)
                id = item["wwn"].to_s.presence || item["serial"].to_s.presence || raise ArgumentError.new("Disk lacks a persistent identifier")

                sequence = "/sys/dev/block/#{item["maj:min"]}/diskseq"

                [id, item["size"].to_s, item["model"].to_s, File.file?(sequence) ? File.read(sequence).strip : ""].to_json
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.stable(item)
                Array(String).from_json(identity(item: item)).first(3).to_json
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.select(path : String, disks = inventory)
                disk = disks.find { |item| item["path"].as_s == path } || raise ArgumentError.new("Unknown disk")
                key = stable(item: disk)

                unless path.matches?(Default::DiskPath) && disks.count { |d| (d["wwn"].to_s.presence || d["serial"].to_s.presence) && stable(item: d) == key } == 1
                    raise ArgumentError.new("Ambiguous disk identity")
                end

                checkInactive(disk: disk)

                Core::Security.runAsSuperUser(propagate: true) do
                    nodes(item: disk).each do |item|
                        device = item["path"].as_s

                        unless Default::DiskPath.matches?(device) && File.realpath(device) == device && File.info(path: device, follow_symlinks: false).type.block_device?
                            raise ArgumentError.new(Default::Unsafe)
                        end

                        signatures = run(name: Default::SignatureTool, args: Default::SignatureArgs + [device]).strip
                        item.as_h[Default::SignatureKey] = JSON::Any.new(signatures)
                    end
                end

                disk
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkInactive(disk)
                points = NativeMount.mountInfo.lines.map(&.split[2])
                children = nodes(item: disk)
                members = Dir.glob(File.join(Default::BtrfsDirectory, "*", Default::Members, "*", Default::DeviceFile)).map do |entry|
                    File.read(filename: entry).strip
                end

                children.each do |item|
                    device = item["maj:min"].as_s
                    mounted = points.includes?(device) || members.includes?(device) || item["mountpoints"].as_a.any? { |m| !m.raw.nil? }
                    holders = Dir.children("/sys/dev/block/#{device}/holders")
                    state = {readOnly: item["ro"].as_bool, mounted: mounted, holders: holders, type: item["type"].as_s}

                    if state[:readOnly] || mounted || !%w(disk part).includes?(state[:type]) || !holders.empty?
                        ISM::Log.current.try &.diagnostic(report: Default::Difference % {item["path"], Default::InactiveCheck, false, state.to_json})

                        raise ArgumentError.new(Default::ActivityChanged)
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.existingLayout?(disk)
                nodes(item: disk).size > 1 || !disk["pttype"].to_s.empty? || !disk["fstype"].to_s.empty? || !disk[Default::SignatureKey].as_s.empty?
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.safeDisk(disk, replace : Bool)
                checkInactive(disk: disk)

                unless existingLayout?(disk: disk) == replace
                    raise ArgumentError.new(Default::GeometryChanged)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.mounts(root : String)
                result = Hash(String, String).new
                lines = NativeMount.mountInfo.lines
                base = root == "/" ? "" : root

                lines.each do |line|
                    fields = line.split
                    path = fields[4]

                    unless path == root || path.starts_with?(base + "/")
                        next
                    end

                    point = path.lchop(base).presence || "/"
                    kind, source = line.partition(" - ")[2].split
                    persistent = (source.starts_with?(Default::DevicePrefix) || source.starts_with?(NativeMount::Default::Descriptors + "/")) && !%w(tmpfs devtmpfs).includes?(kind)

                    unless point == "/" || persistent
                        next
                    end

                    if root == "/" && point.matches?(%r{\A/(?:run|media|mnt|dev|proc|sys)(?:/|$)})
                        next
                    end

                    if result.has_key?(point) || !point.matches?(Default::Destination)
                        raise ArgumentError.new("Ambiguous mount at #{point}")
                    end

                    if fields[5].split(',').includes?("ro")
                        raise ArgumentError.new("Read-only installation mount #{point}")
                    end

                    id = ""

                    if persistent
                        id = Core::Security.runAsSuperUser(propagate: true) do
                            owner = NativeMount.directory(path: path) do |fd|
                                NativeMount::Ownership.new(path: path, namespace: NativeMount.namespace, id: NativeMount.unique(fd: fd))
                            end

                            device = devicePath(source: source, number: fields[2], kind: kind, path: path)
                            evidence = Probe.inspectDevice(path: device)

                            verifyDevice(evidence: evidence, kind: kind, number: fields[2], path: path)

                            NativeMount.confirm(owner: owner)

                            unless NativeMount.mountInfo.lines.select { |current| current.split[4] == path } == [line]
                                raise IO::Error.new(Default::MountChanged % path)
                            end

                            evidence.uuid
                        end
                    end

                    if persistent && id.empty?
                        raise ArgumentError.new("Cannot verify filesystem identity for #{point}")
                    end

                    if point == "/" && root != "/" && !persistent
                        raise ArgumentError.new(Default::NoTarget)
                    end

                    identity = [kind, fields[3], id.presence || source]
                    restrictions = Default::MountFlags & fields[5].split(',')

                    unless restrictions.empty?
                        identity << restrictions.join(',')
                    end

                    result[point] = identity.to_json
                end

                result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.vacant(target)
                target.starts_with?(Default::Parent + "/") && canonical(path: target) == target && Dir.empty?(target) && !mounted(target: target)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.mounted(target)
                NativeMount.mountInfo.lines.any? do |line|
                    path = line.split[4]

                    path == target || path.starts_with?(target + "/")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.canonical(path)
                root = File.expand_path(path).rstrip('/').presence || "/"

                unless root == path.rstrip('/') || root == "/" && path == "/"
                    raise ArgumentError.new(Default::Unsafe)
                end

                unless root.matches?(Default::Destination) && File.realpath(root) == root && Dir.exists?(root)
                    raise ArgumentError.new(Default::Unsafe)
                end

                root
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
