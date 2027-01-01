module ISM::Storage::Transaction
    # Only plan resolution can offer recovery. Other operations keep the journal guard.
    def self.reviewRecovery(target)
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

            path = Registry.file(target: target, name: Default::Journal)
            archive = path + Default::ArchiveSuffix + Random::Secure.hex(16)

            File.rename(old_filename: path, new_filename: archive)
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
        table = Core::Security.runAsSuperUser(propagate: true) do
            Run.run(name: Default::PartitionTool, args: Default::ReadTable + [path])
        end

        unless table.starts_with?(Default::GptHeader)
            raise ArgumentError.new(Default::TableChanged)
        end

        entries = Run.nodes(item: disk).map do |item|
            {item["path"], item["maj:min"], item["start"], item["size"], item[Default::SignatureKey]}
        end

        volumes = journal.select { |key, _| key.starts_with?(Default::VolumeKey) }

        Digest::SHA256.hexdigest({table, entries, volumes}.to_json)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verifiedStep(target, journal, step)
        disk = Run.select(path: journal["disk"])

        unless Run.identity(item: disk) == journal["identity"]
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

        unless step && !layout.encryption && !layout.lvm && !layout.sanitise &&
               journal["disk"]? == path && journal["identity"]? == fields["identity"] &&
               journal[Default::PlanKey]? == Digest::SHA256.hexdigest(fields.to_json) &&
               journal[Default::InitialKey]?.try { |value| Digest::SHA256.hexdigest(value) } == fields["snapshot"] &&
               journal[Default::CurrentKey]? == recoverySnapshot(disk: disk, journal: journal) &&
               disk["children"].as_a.size == layout.volumes.size
            raise ArgumentError.new(Default::ResumeBlocked)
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
