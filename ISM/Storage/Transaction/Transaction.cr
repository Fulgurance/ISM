module ISM
    module Storage
        module Transaction
            alias Run = Discovery

            def self.check(target, disk, layout, recovery = nil)
                unless Registry.read(target: target, name: Default::Journal) == recovery
                    raise ArgumentError.new(Default::JournalChanged)
                end

                if layout.sanitise
                    raise ArgumentError.new("No validated sanitisation method for this device. No changes made.")
                end

                unless Discovery.vacant(target: target)
                    raise ArgumentError.new("Choose an empty, unmounted installation directory under /mnt")
                end

                current = target

                until current == "/"
                    info = File.info(current, follow_symlinks: false)

                    unless Target.protected?(info: info)
                        raise ArgumentError.new("Use a root-owned target without writable parent directories")
                    end

                    current = File.dirname(current)
                end

                Run.safeDisk(disk: disk, replace: !!recovery || layout.wipe)

                available = File.read("/proc/filesystems").lines.map(&.split.last)

                layout.volumes.each do |volume|
                    unless Default::FileSystems.has_key?(volume.fs)
                        next
                    end

                    kind = volume.fs == "Fat32" ? "vfat" : volume.fs.downcase

                    unless available.includes?(kind)
                        Run.run(name: "modprobe", args: ["--dry-run", kind])
                    end
                end

                commands = %w(sfdisk lsblk wipefs)

                if layout.encryption
                    commands << "cryptsetup"
                end

                if layout.lvm
                    commands << "lvm"
                end

                if layout.swapFile > 0 || layout.volumes.any? { |v| v.fs == "Swap" }
                    commands << "mkswap"
                end

                layout.volumes.each do |v|
                    if tool = Default::FileSystems[v.fs]?
                        commands << tool
                    end
                end

                commands.uniq.each { |name| Run.tool(name: name) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.inspectPlan(fields = Registry.pending)
                unless fields
                    raise ArgumentError.new(Default::ProposalChanged)
                end

                Validation.inspectDisk(fields: fields, phase: Default::Inspecting) do |disk, expected|
                    Validation.registration(target: Registry.root, fields: fields)

                    journal = Registry.read(target: Registry.root, name: Default::Journal)
                    resuming = journal && !lockRefusal?(journal: journal, fields: fields)

                    unless resuming
                        Validation.compare(expected: expected, detected: disk, fields: fields)
                    end

                    layout = Layout.new.parse(args: Array(String).from_json(fields["args"]), capacity: disk["size"].as_i64,
                                              efi: Dir.exists?("/sys/firmware/efi"), replace: Layout.replacement?(fields: fields))

                    if journal && resuming
                        validateResume(journal: journal, fields: fields, disk: disk, layout: layout)
                    end

                    unless (resuming ? Run.stable(item: disk) == journal.not_nil!["stable"] : fields["identity"] == Run.identity(item: disk))
                        raise ArgumentError.new(Default::DiskChanged)
                    end

                    unless fields["boot"] == layout.boot
                        Validation.mismatch(reason: Default::BootChanged, expected: fields["boot"], detected: layout.boot)
                    end

                    Run.safeDisk(disk: disk, replace: layout.wipe || !!resuming)
                    {disk, layout}
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.preview
                disk, layout = inspectPlan

                View.plan(disk: disk, layout: layout, target: Registry.root)
                puts "    #{Core::Interface.hint(text: Default::Pending)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.secret(label)
                bytes = [] of UInt8

                STDOUT.flush
                ISM::Log.hidden = true

                print "    #{label.ljust(16)}"
                STDOUT.flush

                STDIN.raw do |tty|
                    loop do
                        value = tty.read_byte || raise IO::EOFError.new

                        case value
                        when 3, 4, 27
                            raise ArgumentError.new("Passphrase cancelled")
                        when 10, 13
                            break
                        when 8, 127
                            unless bytes.empty?
                                bytes.pop
                                print "\b \b"
                            end
                        when 32..126
                            if bytes.size < 512
                                bytes << value
                                print "*"
                            else
                                raise ArgumentError.new("Passphrase too long")
                            end
                        else
                            raise ArgumentError.new("Use printable ASCII characters")
                        end

                        STDOUT.flush
                    end
                end

                puts

                if bytes.empty?
                    raise ArgumentError.new("Empty passphrase")
                end

                String.new(bytes.to_unsafe, bytes.size)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                ISM::Log.hidden = false
                bytes.try &.fill(0_u8)
            end

            def self.review(target, disk, layout)
                View.plan(disk: disk, layout: layout, target: target, resolving: true)
                Requirements.review(layout: layout)

                if active = Registry.read(target: target, name: Default::ActiveFile)
                    View.differences(target: target, expected: active, actual: Discovery.mounts(root: target))
                    puts Default::Notice
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.resolve(proposal, &)
                target = Registry.root
                recovery = Registry.read(target: target, name: Default::Journal)
                reviewed = Registry.pending

                if recovery && reviewed && lockRefusal?(journal: recovery, fields: reviewed)
                    raise ArgumentError.new(Default::JournalChanged)
                end

                unless reviewed && reviewed == proposal
                    raise ArgumentError.new(Default::ProposalChanged)
                end

                disk, layout = inspectPlan(fields: reviewed)

                check(target: target, disk: disk, layout: layout, recovery: recovery)

                yield disk, layout

                Validation.proposal(expected: reviewed)

                unless STDIN.tty? && STDOUT.tty?
                    raise ArgumentError.new(Default::ExecutionTerminal)
                end

                path = disk["path"].as_s
                question = layout.wipe ? Default::EraseQuestion % path : Default::ApplyQuestion

                if recovery
                    question = Default::ResumeQuestion
                end

                View.ask(text: question, warning: layout.wipe || !!recovery)

                unless Ism.getUserAgreement
                    return false
                end

                Ism.prepareSources
                Ism.verifyPendingProfile

                password = ""

                if layout.encryption
                    password = secret(label: "Passphrase")

                    unless password == secret(label: "Confirm")
                        raise ArgumentError.new("Passphrases do not match")
                    end
                end

                Core::Security.runAsSuperUser(propagate: true) do
                    Validation.proposal(expected: reviewed)

                    fresh, _ = inspectPlan(fields: reviewed)

                    check(target: target, disk: fresh, layout: layout, recovery: recovery)

                    protection = Recovery.authorise(target: target, disk: fresh, recovery: recovery, password: password)

                    unless protection
                        return false
                    end

                    Validation.proposal(expected: reviewed)

                    fresh, _ = inspectPlan(fields: reviewed)

                    check(target: target, disk: fresh, layout: layout, recovery: recovery)

                    Core::Operation.transaction do
                        execute(target: target, disk: fresh, layout: layout, password: password, reviewed: reviewed, recovery: recovery, protection: protection)
                    end
                end

                Registry.verify(target: target)
                puts "    Storage configured".colorize(:green)
                true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.partition(path, number)
                device = path + (path[-1].ascii_number? ? "p" : "") + number.to_s

                50.times do
                    if File.exists?(device) && File.info(device, follow_symlinks: false).type.block_device?
                        return device
                    end

                    sleep 100.milliseconds
                end

                raise IO::Error.new("Missing partition #{device}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.checkpoint(target, journal, step, verification = false)
                # A finished write needs durable evidence before we honour cancellation.
                unless verification
                    Core::Operation.boundary
                end

                if previous = journal[Default::Step]?
                    journal[Default::Last] = previous
                end

                journal[Default::Step] = step

                Registry.save(target: target, name: Default::Journal, fields: journal)
                ISM::Log.event(kind: ISM::Log::Default::Storage, status: ISM::Log::Default::Started, detail: step, durable: true)
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.recordFailure(target, journal, failure)
                reason = ISM::Log::Session.safe(text: failure.message.to_s)[0, 280]

                ISM::Log.event(kind: ISM::Log::Default::Storage, status: ISM::Log::Default::Failed, detail: reason, durable: true)

                if Registry.read(target: target, name: Default::Journal) == journal
                    journal[Default::Failure] = reason

                    Registry.save(target: target, name: Default::Journal, fields: journal)
                end
            rescue
                STDERR.puts Default::JournalError
            end

            private def self.cleanup(name, args)
                Run.run(name: name, args: args)
            rescue failure
                STDERR.puts Default::CleanupError % ISM::Log::Session.safe(text: failure.message.to_s)
            end

            # Only an exact nonblocking lock refusal proves that sfdisk never began writing.
            private def self.writeTable(target, disk, layout, reviewed, journal, flags, script)
                path = journal["disk"]
                deadline = nil
                announced = false

                Core::Display.heading(text: Default::Preparing)

                loop do
                    marked = false

                    begin
                        if deadline
                            fresh, _ = inspectPlan(fields: reviewed)

                            check(target: target, disk: fresh, layout: layout)
                        end

                        Run.run(name: Default::PartitionTool, args: ["--no-act"] + flags, input: script)

                        Validation.inspectDisk(fields: reviewed, phase: Default::WriteCheck) do |latest|
                            Validation.compare(expected: disk, detected: latest, fields: reviewed)
                            Run.safeDisk(disk: latest, replace: layout.wipe)
                            Validation.proposal(expected: reviewed)
                            Validation.registration(target: target, fields: reviewed)
                            Validation.vacant(target: target)
                        end

                        unless announced
                            announced = true

                            puts "#{Default::CreatingTable}#{path.colorize(Core::Colour::Default::Purple)}"
                        end

                        if deadline && Time.instant >= deadline
                            raise DiskLocked.new(device: path)
                        end

                        checkpoint(target: target, journal: journal, step: Default::Partitioning % path)

                        marked = true

                        Run.run(name: Default::PartitionTool, args: flags, input: script)
                        return
                    rescue locked : DiskLocked
                        if marked
                            unless Registry.read(target: target, name: Default::Journal) == journal
                                raise ArgumentError.new(Default::JournalChanged)
                            end

                            Registry.remove(target: target, name: Default::Journal)
                            journal.delete(Default::Step)
                        end

                        Core::Operation.boundary

                        unless deadline
                            deadline = Time.instant + Default::LockTimeout

                            puts "#{Default::LockWaiting}#{path.colorize(Core::Colour::Default::Purple)}"
                        end

                        remaining = deadline - Time.instant
                        elapsed = (Default::LockTimeout - remaining).total_seconds.to_i

                        if elapsed > 0 && Core::Terminal.supportsAnimation
                            View.waiting(device: path, elapsed: elapsed)
                        end

                        if remaining <= Time::Span.zero
                            raise locked
                        end

                        sleep([remaining, Default::LockInterval].min)

                        if Time.instant >= deadline
                            raise locked
                        end
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.fixedPartitions(layout)
                layout.volumes.select { |v| %w(BiosBoot Fat32).includes?(v.fs) || (layout.encryption || layout.lvm) && v.point == "/boot" }
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.partitionScript(layout, fixed, data)
                lines = ["label: gpt"]

                (fixed + data).each_with_index do |v, i|
                    if (layout.encryption || layout.lvm) && i == fixed.size
                        total = data.sum(&.bytes) + 64 * Default::MiB
                        kind = layout.encryption ? "CA7D7CCB-63ED-4C53-861C-1742536059CC" : "E6D6D379-F507-44C2-A23C-238F2A3DF928"

                        lines << "size=#{total // Default::MiB}MiB, type=#{kind}"
                        break
                    end

                    type = {"Fat32" => "U", "BiosBoot" => "21686148-6449-6E6F-744E-656564454649", "Swap" => "S"}.fetch(v.fs, "L")

                    lines << "size=#{v.bytes // Default::MiB}MiB, type=#{type}"
                end

                lines.join("\n") + "\n"
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.execute(target, disk, layout, password, reviewed, recovery, protection)
                path = disk["path"].as_s
                id = Digest::SHA256.hexdigest(Run.stable(item: disk))[0, 12]
                group = "ism" + id
                mapping = "crypt" + id
                mounted = [] of Core::Linux::Mount::Ownership
                opened = false
                activated = false
                committed = false
                fixed = fixedPartitions(layout: layout)
                data = layout.volumes - fixed
                fstab = [] of String
                crypttab = ""
                devices = Hash(String, String).new

                if layout.encryption && !layout.lvm && data.size > 1
                    raise ArgumentError.new("Multiple encrypted volumes require withLvm")
                end

                if File.exists?("/dev/#{group}") || File.exists?("/dev/mapper/#{mapping}")
                    raise ArgumentError.new("Storage name already in use")
                end

                unless File.realpath(path) == path && File.info(path).type.block_device?
                    raise ArgumentError.new(Default::Unsafe)
                end

                Run.preflight(target: target)

                layout.volumes.map(&.fs).uniq.each do |format|
                    if Default::FileSystems.has_key?(format)
                        kind = format == "Fat32" ? "vfat" : format.downcase

                        unless Default::MountOptions.has_key?(kind)
                            raise ArgumentError.new(Default::Unsafe)
                        end

                        Core::Linux::Mount.context(kind: kind) { |_| true }
                    end
                end

                signatures = Run.run(name: Default::SignatureTool, args: Default::SignatureArgs + [path])

                if !recovery && !layout.wipe && !signatures.strip.empty?
                    raise ArgumentError.new("Existing signatures protected")
                end

                gpt = recovery.try(&.["gpt"]) || UUID.random.to_s
                script = partitionScript(layout: layout, fixed: fixed, data: data).sub("label: gpt", "label: gpt\nlabel-id: #{gpt}")
                wipe = layout.wipe ? "always" : "never"
                flags = ["--lock=nonblock", "--wipe", wipe, "--wipe-partitions", wipe, path]
                journal = recovery.try(&.dup) || {"disk" => path, "identity" => Run.identity(item: disk), "layout" => script,
                    Default::InitialKey => disk.to_json, Default::PlanKey => Digest::SHA256.hexdigest(reviewed.to_json)}

                journal["gpt"] = gpt
                journal["stable"] = Run.stable(item: disk)
                journal["identity"] = Run.identity(item: disk)
                journal["boot"] = File.read(Recovery::Default::Boot).strip

                journal.merge!(protection)

                if recovery
                    unless journal["layout"] == script
                        raise ArgumentError.new(Default::LayoutChanged)
                    end

                    journal.delete(Default::Failure)
                else
                    if session = ISM::Log.current
                        journal[Default::Session] = session.id
                    end

                    writeTable(target: target, disk: disk, layout: layout, reviewed: reviewed, journal: journal, flags: flags, script: script)
                    checkpoint(target: target, journal: journal, step: Default::PartitionCheck, verification: true)
                end

                unless recovery
                    verifiedStep(target: target, journal: journal, step: Default::TableReady)
                end

                fixed.each_with_index { |v, i| devices[v.point] = partition(path: path, number: i + 1) }

                if layout.encryption || layout.lvm
                    container = partition(path: path, number: fixed.size + 1)

                    if layout.encryption
                        encrypted = journal[Recovery::Default::Luks]?
                        uuid = encrypted || UUID.random.to_s

                        unless encrypted
                            journal[Recovery::Default::Luks] = uuid

                            checkpoint(target: target, journal: journal, step: Default::EncryptionStep)
                            Run.run(name: "cryptsetup", args: ["luksFormat", "--uuid", uuid, "--batch-mode", "--type", "luks2", "--key-file", "-", container], input: password)
                        end

                        unless Run.run(name: "cryptsetup", args: ["luksUUID", container]).strip == uuid && volumeIdentity(device: container) == uuid
                            raise IO::Error.new(Default::ResumeBlocked)
                        end

                        unless encrypted
                            verifiedStep(target: target, journal: journal, step: Recovery::Default::Unlocked)
                        end

                        crypttab = "#{mapping} UUID=#{uuid} none luks\n"

                        Core::Operation.boundary
                        Run.run(name: "cryptsetup", args: ["open", "--key-file", "-", container, mapping], input: password)

                        opened = true
                        container = "/dev/mapper/#{mapping}"
                    end

                    if layout.lvm
                        if expected = journal[Recovery::Default::Group]?
                            unless groupEvidence(container: container, group: group, count: data.size) == expected
                                raise IO::Error.new(Default::ResumeBlocked)
                            end

                            Run.run(name: "lvm", args: ["vgchange", "--devices", container, "-ay", group])

                            activated = true
                        else
                            checkpoint(target: target, journal: journal, step: Default::VolumeStep)
                            Run.run(name: "lvm", args: ["pvcreate", "--devices", container, "--yes", container])
                            checkpoint(target: target, journal: journal, step: "Creating volume group")
                            Run.run(name: "lvm", args: ["vgcreate", "--devices", container, group, container])

                            activated = true

                            data.each_with_index do |v, i|
                                name = "volume#{i}"

                                checkpoint(target: target, journal: journal, step: "Creating #{name}")
                                Run.run(name: "lvm", args: ["lvcreate", "--devices", container, "-L", "#{v.bytes // Default::MiB}M", "-n", name, group, "-y"])
                            end

                            journal[Recovery::Default::Group] = groupEvidence(container: container, group: group, count: data.size)

                            verifiedStep(target: target, journal: journal, step: Recovery::Default::Ready)
                        end

                        data.each_with_index { |v, i| devices[v.point] = "/dev/#{group}/volume#{i}" }
                    else
                        devices["/"] = container
                    end
                else
                    data.each_with_index { |v, i| devices[v.point] = partition(path: path, number: fixed.size + i + 1) }
                end

                # Group discovery only. Independent probes still guard destructive work.
                if recovery
                    known = Hash(String, String).new

                    devices.each_value do |device|
                        if value = journal[Default::VolumeKey + device]?
                            known[device] = value
                        end
                    end

                    Core::Linux::VolumeProbe.checkBatch(expected: known)
                end

                # Independently recheck recorded volumes before any remaining format.
                remaining = layout.volumes.any? { |v| v.fs != "BiosBoot" && !journal.has_key?(Default::VolumeKey + devices[v.point]) }

                journal.each do |key, value|
                    if key.starts_with?(Default::VolumeKey)
                        device = key.lchop(Default::VolumeKey)

                        unless devices.has_value?(device) && (!remaining || volumeIdentity(device: device) == value)
                            raise IO::Error.new(Default::ResumeBlocked)
                        end
                    end
                end

                layout.volumes.sort_by(&.point).each do |v|
                    if v.fs == "BiosBoot"
                        next
                    end

                    dev = devices[v.point]
                    key = Default::VolumeKey + dev

                    unless journal.has_key?(key)
                        if v.fs.in?("Ext4", "Btrfs", "Swap", "Xfs")
                            journal["uuid:" + dev] = UUID.random.to_s
                        end

                        checkpoint(target: target, journal: journal, step: Default::Formatting % dev)

                        if v.fs == "Swap"
                            Run.run(name: "mkswap", args: ["-U", journal["uuid:" + dev], dev])
                        elsif v.fs == "Fat32"
                            Run.run(name: "mkfs.fat", args: ["-F", "32", dev])
                        else
                            args = case v.fs
                                   when "Xfs" then ["-m", "uuid=" + journal["uuid:" + dev], dev]
                                   when "Ext4", "Btrfs" then ["-U", journal["uuid:" + dev], dev]
                                   else [dev]
                                   end

                            Run.run(name: Default::FileSystems[v.fs], args: args)
                        end
                    end

                    uuid = volumeIdentity(device: dev)

                    if planned = journal["uuid:" + dev]?
                        unless planned == uuid
                            raise IO::Error.new(Default::ResumeBlocked)
                        end
                    end

                    if previous = journal[key]?
                        unless previous == uuid
                            Validation.mismatch(reason: Default::VolumeChanged % dev, expected: previous, detected: uuid)
                        end
                    else
                        journal[key] = uuid

                        verifiedStep(target: target, journal: journal, step: Default::VolumeReady % dev)
                    end
                end

                layout.volumes.sort_by(&.point).each do |v|
                    if v.fs == "BiosBoot"
                        next
                    end

                    dev = devices[v.point]
                    fs = v.fs == "Fat32" ? "vfat" : v.fs.downcase
                    uuid = journal[Default::VolumeKey + dev]

                    if v.point == "swap"
                        fstab << "UUID=#{uuid} none swap sw 0 0"
                        next
                    end

                    dest = File.join(target, v.point).rstrip('/')
                    opts = fs == "vfat" ? "umask=0077" : "defaults"

                    if recovery
                        ensureDestination(target: target, destination: dest)
                    end

                    Core::Operation.boundary
                    Dir.mkdir_p(path: dest)

                    unless File.realpath(dest) == dest
                        raise ArgumentError.new(Default::Unsafe)
                    end

                    checkpoint(target: target, journal: journal, step: Default::Mounting % dev)
                    Run.attach(device: dev, path: dest, kind: fs, uuid: uuid, options: opts, mounted: mounted)

                    checkpoint(target: target, journal: journal, step: Default::Verifying % dev)

                    Core::Linux::Mount.confirm(owner: mounted.last)

                    fstab << "UUID=#{uuid} #{v.point} #{fs} #{opts} 0 #{fs == "ext4" ? (v.point == "/" ? 1 : 2) : 0}"
                end

                if layout.swapFile > 0
                    swap = File.join(target, "swapfile")

                    checkpoint(target: target, journal: journal, step: Default::SwapStep)
                    File.open(swap, "wx", 0o600) do |file|
                        zeros = Bytes.new(Default::MiB.to_i, 0_u8)

                        (layout.swapFile // Default::MiB).times { file.write(zeros) }
                        file.fsync
                    end

                    Core::Operation.boundary
                    Run.run(name: "mkswap", args: [swap])
                    fstab << "/swapfile none swap sw 0 0"
                end

                checkpoint(target: target, journal: journal, step: Default::ConfigurationStep)
                if recovery
                    ensureDestination(target: target, destination: File.join(target, "etc"))

                    if File.info?(path: File.join(target, "etc/fstab"), follow_symlinks: false)
                        raise ArgumentError.new(Default::ResumeBlocked)
                    end
                end

                Dir.mkdir_p(File.join(target, "etc"))
                File.write(File.join(target, "etc/fstab"), fstab.join("\n") + "\n")

                unless crypttab.empty?
                    File.write(File.join(target, "etc/crypttab"), crypttab)
                end

                checkpoint(target: target, journal: journal, step: Default::RegisterStep)
                actual = Run.mounts(root: target)

                unless actual.size == mounted.size && actual.has_key?("/")
                    raise ArgumentError.new(Default::MountChanged % target)
                end

                # Only these volumes were freshly formatted and verified in this transaction.
                mounted.reverse_each do |owner|
                    Core::Linux::Mount.confirm(owner: owner)

                    destination = owner.path
                    point = destination.lchop(target).presence || "/"
                    fs = Array(String).from_json(actual[point]).first

                    if Default::Create.any? { |kind| kind.downcase == fs }
                        File.chown(path: destination, uid: Core::Security::Default::Id, gid: Core::Security::Default::Id, follow_symlinks: false)
                    end
                end

                # Finish publication as one step once registration starts.
                Recovery.publish(target: target, operation: Recovery::Default::Terminal) do |state|
                    state[Default::Layers] = Requirements.layers(layout: layout)
                    state[Default::ActiveFile] = actual

                    state.delete(Default::PendingFile)
                    state.delete(Default::Journal)
                end

                committed = true
                ISM::Log.event(kind: ISM::Log::Default::Storage, status: ISM::Log::Default::Completed, detail: path, durable: true)
            rescue ismFailure
                ISM::Log.storageFailure = true

                if journal && path
                    recordFailure(target: target, journal: journal, failure: ismFailure)
                end

                ISM::Error.propagate(ismFailure)
            ensure
                unless committed
                    released = mounted.try { |entries| Core::Linux::Mount.rollback(mounts: entries) }

                    if released && activated && group
                        cleanup(name: "lvm", args: ["vgchange", "-an", group])
                    end

                    if released && opened && mapping
                        cleanup(name: "cryptsetup", args: ["close", mapping])
                    end
                end
            end
        end
    end
end
