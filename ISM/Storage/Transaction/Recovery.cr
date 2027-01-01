module ISM::Storage::Transaction

    # Only plan resolution can offer recovery. Other operations keep the journal guard.
    def self.reviewRecovery(target)
        Core::Security.runAsSuperUser(propagate: true) { Recovery.restore(target: target) }

        journal = Registry.read(target: target, name: Default::Journal)

        unless journal
            return false
        end

        fields = Registry.pending

        unless fields && target == Registry.root && Default::Child.matches?(target) && STDIN.tty? && STDOUT.tty?
            Registry.checkJournal(target: target)
            return true
        end

        unless lockRefusal?(journal: journal, fields: fields)
            if journal.has_key?(Default::CurrentKey)
                inspectPlan(fields: fields)
                return false
            end

            Registry.checkJournal(target: target)
            return true
        end

        verifyRefusal(target: target, journal: journal, fields: fields)

        unless View.clearPrevious?(target: target, journal: journal)
            puts Default::Unchanged
            return true
        end

        Core::Security.runAsSuperUser(propagate: true) do
            verifyRefusal(target: target, journal: journal, fields: fields)

            Registry.remove(target: target, name: Default::Journal)
        end

        ISM::Log.event(kind: ISM::Log::Default::Storage, status: ISM::Log::Default::Completed, detail: Default::Archived, durable: true)
        puts Default::Archived
        puts "    #{Core::Interface.hint(text: Default::Pending)}"
        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.lockRefusal?(journal, fields)
        path = fields["path"]

        journal["disk"]? == path && journal["identity"]? == fields["identity"] &&
            journal[Default::Step]? == Default::Partitioning % path &&
            journal[Default::Failure]? == Default::Refused % path &&
            !journal.has_key?(Default::Last) && !journal.has_key?(Default::CurrentKey) &&
            !journal.keys.any? { |key| key.starts_with?(Default::VolumeKey) }
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verifyRefusal(target, journal, fields)
        _, layout = inspectPlan(fields: fields)
        fixed = fixedPartitions(layout: layout)
        script = partitionScript(layout: layout, fixed: fixed, data: layout.volumes - fixed)

        script = script.sub("label: gpt", "label: gpt\nlabel-id: #{journal["gpt"]}")

        unless journal["layout"]? == script
            raise ArgumentError.new(Default::LayoutChanged)
        end

        if journal.has_key?(Default::PlanKey) && journal[Default::PlanKey] != Digest::SHA256.hexdigest(fields.to_json)
            raise ArgumentError.new(Default::ProposalChanged)
        end

        unless Run.vacant(target: target) && fields == Registry.pending && Registry.read(target: target, name: Default::Journal) == journal
            raise ArgumentError.new(Default::JournalChanged)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.volumeIdentity(device)
        uuid = Core::Linux::VolumeProbe.inspectDevice(path: device).uuid

        unless uuid.matches?(/\A[\da-fA-F-]+\z/)
            raise ArgumentError.new(Default::VolumeChanged % device)
        end

        uuid
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.recoverySnapshot(disk, journal)
        path = disk["path"].as_s
        table, layout = Core::Security.runAsSuperUser(propagate: true) do
            dump = Run.run(name: Default::PartitionTool, args: Default::ReadTable + [path])
            evidence = Core::Linux::VolumeProbe.partitionEvidence(path: path, expected: journal["gpt"], partitions: disk["children"].as_a)

            {dump, evidence}
        end

        unless table.starts_with?(Default::GptHeader)
            raise ArgumentError.new(Default::TableChanged)
        end

        entries = ([disk] + disk["children"].as_a).map do |item|
            device = item["path"].as_s
            signatures = Core::Security.runAsSuperUser(propagate: true) do
                unless Default::DiskPath.matches?(device) && File.realpath(device) == device && File.info(path: device, follow_symlinks: false).type.block_device?
                    raise ArgumentError.new(Default::Unsafe)
                end

                Run.run(name: Default::SignatureTool, args: Default::SignatureArgs + [device]).strip
            end

            {device, item["start"], item["size"], item["partuuid"], item["ptuuid"], item["uuid"], item["fstype"], signatures}
        end

        volumes = journal.select { |key, _| key.starts_with?(Default::VolumeKey) }

        Digest::SHA256.hexdigest({table, layout, entries, volumes}.to_json)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verifiedStep(target, journal, step)
        disk = Run.inventory.find { |item| item["path"].as_s == journal["disk"] } || raise IO::Error.new(Default::DiskChanged)

        unless Run.identity(item: disk) == journal["identity"] && disk["ptuuid"].to_s.downcase == journal["gpt"]
            raise ArgumentError.new(Default::DiskChanged)
        end

        journal[Default::CurrentKey] = recoverySnapshot(disk: disk, journal: journal)

        checkpoint(target: target, journal: journal, step: step, verification: true)
        Core::Operation.boundary
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.validateResume(journal, fields, disk, layout)
        path = fields["path"]
        step = journal[Default::Step]?

        layered = layout.encryption || layout.lvm
        count = layered ? fixedPartitions(layout: layout).size + 1 : layout.volumes.size

        unless step && !layout.sanitise && disk["ptuuid"].to_s.downcase == journal["gpt"] &&
               journal["disk"]? == path && journal["stable"]? == Run.stable(item: disk) &&
               journal[Default::PlanKey]? == Digest::SHA256.hexdigest(fields.to_json) &&
               journal[Default::InitialKey]?.try { |value| Digest::SHA256.hexdigest(value) } == fields["snapshot"] &&
               journal[Default::CurrentKey]? == recoverySnapshot(disk: disk, journal: journal) &&
               disk["children"].as_a.size == count
            raise ArgumentError.new(Default::ResumeBlocked)
        end

        if journal["boot"] == File.read(Recovery::Default::Boot).strip && journal["identity"] != Run.identity(item: disk)
            raise IO::Error.new(Default::DiskChanged)
        end

        if layered
            layeredResume(journal: journal, layout: layout, step: step)
            return
        end

        ready = step == Default::TableReady
        mounting = false
        completed = 0
        required = layout.volumes.count { |volume| volume.fs != "BiosBoot" }

        disk["children"].as_a.each do |item|
            device = item["path"].as_s
            uuid = journal[Default::VolumeKey + device]?

            unless uuid
                next
            end

            actual = Core::Security.runAsSuperUser(propagate: true) { volumeIdentity(device: device) }

            unless uuid == actual
                raise ArgumentError.new(Default::ResumeBlocked)
            end

            completed += 1
            ready ||= step == Default::VolumeReady % device
            mounting ||= step == Default::Mounting % device || step == Default::Verifying % device
        end

        recorded = journal.keys.count { |key| key.starts_with?(Default::VolumeKey) }

        unless completed == recorded && completed <= required && (ready || (mounting && completed == required))
            raise ArgumentError.new(Default::ResumeBlocked)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.layeredResume(journal, layout, step)
        complete = journal.keys.select { |key| key.starts_with?(Default::VolumeKey) }
        required = layout.volumes.count { |volume| volume.fs != "BiosBoot" }
        ready = complete.empty? && (step == Default::TableReady ||
                (layout.encryption && step == Recovery::Default::Unlocked && journal.has_key?(Recovery::Default::Luks)) ||
                (layout.lvm && step == Recovery::Default::Ready && journal.has_key?(Recovery::Default::Group)))

        complete.each do |key|
            device = key.lchop(Default::VolumeKey)
            ready ||= step == Default::VolumeReady % device
            ready ||= complete.size == required && step.in?(Default::Mounting % device, Default::Verifying % device)
        end

        unless ready && complete.size <= required
            raise IO::Error.new(Default::ResumeBlocked)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.groupEvidence(container, group, count)
        args = ["--readonly", "--devices", container, "--noheadings", "--separator", "|", "--units", "b", "--nosuffix"]
        physical = Run.run(name: "lvm", args: ["pvs"] + args + ["-o", "pv_uuid,vg_uuid,vg_name,pv_count", container]).strip.split('|').map(&.strip)
        logical = Run.run(name: "lvm", args: ["lvs"] + args + ["-o", "lv_uuid,lv_name,lv_size,vg_uuid", group]).lines.map { |line| line.split('|').map(&.strip) }.sort

        unless physical.size == 4 && !physical[0].empty? && !physical[1].empty? && physical[2] == group && physical[3] == "1" &&
               logical.size == count && logical.all? { |row| row.size == 4 && !row.first.empty? && row[3] == physical[1] } &&
               logical.map(&.[1]).sort == Array.new(count) { |i| "volume#{i}" }.sort
            raise IO::Error.new(Default::ResumeBlocked)
        end

        {physical, logical}.to_json
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.ensureDestination(target, destination)
        current = destination

        until current == target
            if File.symlink?(current) || !current.starts_with?(target + "/")
                raise ArgumentError.new(Default::Unsafe)
            end

            current = File.dirname(current)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
