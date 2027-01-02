module ISM::Storage::Recovery

    alias Mount = Core::Linux::Mount

    def self.location(target)
        path = Ism.hostSettings.recoveryPath

        validatePath(path: path)

        if path == Policy::Auto
            path = Mount.mountInfo.lines.any? { |line| line.split[4] == D::Live } ? D::Live : Storage::Default::State
        end

        File.join(path, identifier(target: target))
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.medium(path, disk)
        base = File.dirname(path)

        Integrity.recoveryDirectory(path: base)

        mounts = Mount.mountInfo.lines.map(&.split).select { |fields| fields[4] == base || base.starts_with?(fields[4].rstrip('/') + "/") }
        row = mounts.max_by { |fields| fields[4].size }
        kind = row[row.index("-").not_nil! + 1]
        parent = File.realpath("/sys/dev/block/" + row[2])
        selected = File.realpath("/sys/class/block/" + File.basename(disk))

        unless mounts.count { |fields| fields[4] == row[4] } == 1 && D::SafeTypes.includes?(kind) &&
               row[5].split(',').includes?("rw") && (base == Storage::Default::State || row[4] != "/") &&
               !parent.starts_with?("/sys/devices/virtual/") && parent != selected && !parent.starts_with?(selected + "/")
            raise IO::Error.new(D::Missing)
        end

        unless LibC.linuxVolume(base, out capacity) == 0 && capacity.fragmentSize > 0 &&
               capacity.availableBlocks > D::Reserve // capacity.fragmentSize && capacity.availableFiles >= 8
            raise IO::Error.new(D::Missing)
        end

        mount = Mount.directory(path: base) { |fd| Mount.unique(fd: fd) }

        {File.read(D::Boot).strip, mount, row[2], parent}.to_json
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.confirmMedium(journal)
        if path = journal[D::Location]?
            current = medium(path: path, disk: journal["disk"])

            unless current == journal["medium"] && Mount.directory(path: path) { |fd| Mount.unique(fd: fd) } == Mount.directory(path: File.dirname(path)) { |fd| Mount.unique(fd: fd) }
                raise IO::Error.new(D::Changed)
            end

            Integrity.recoveryDirectory(path: path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.authorise(target, disk, recovery, password)
        settings = Ism.hostSettings
        mode = settings.storageRecovery
        fields = Fields.new

        current(target: target, complete: true)

        if mode == Policy::Off
            if recovery && (recovery[D::Mode] != mode || recovery["boot"] != File.read(D::Boot).strip)
                raise IO::Error.new(D::Changed)
            end

            View.ask(text: D::Consent, warning: true)

            unless Ism.getUserAgreement
                return nil
            end

            return {D::Mode => mode, "boot" => File.read(D::Boot).strip}
        end

        path = location(target: target)
        fields[D::Location] = path
        fields["medium"] = medium(path: path, disk: disk["path"].as_s)

        if index
            anchor
            fields[D::Mode] = D::Hardware
        else
            rules = Core::Security::Resolution.parse(data: settings.fallbackRules)

            unless mode == Policy::Auto && rules.fallback(name: Policy::Recovery) == Policy::ReducedMode
                raise IO::Error.new(D::Reduced)
            end

            View.ask(text: D::HostOnly, warning: true)

            unless Ism.getUserAgreement
                return nil
            end

            fields[D::Mode] = D::Host
        end

        if recovery
            unless recovery[D::Mode] == fields[D::Mode] && recovery[D::Location] == path
                raise IO::Error.new(D::Changed)
            end
        end

        root = home(target: target)

        if path != root
            Integrity.recoveryDirectory(path: path, create: true)
            confirmMedium(journal: fields.merge({"disk" => disk["path"].as_s}))
            mirror(target: target, path: path, password: password, resume: !!recovery)
        end

        fields
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.mirror(target, path, password, resume)
        root = home(target: target)
        _, head, _ = current(target: target, complete: true)
        seed = Integrity.recoveryKey(directory: File.join(root, D::Identity))
        key = Signature.publicKey(seed: seed, retain: true)
        portable = File.join(path, D::Portable)

        Integrity.recoveryDirectory(path: path, create: true)

        if File.info?(path: File.join(path, D::Head), follow_symlinks: false)
            saved = Integrity.recoveryRead(path: File.join(path, D::Head))
            state, _ = load(directory: path, target: target, key: key, head: saved, complete: true)

            if (resume ? saved != head : state.has_key?(Storage::Default::Journal))
                raise IO::Error.new(D::Changed)
            end
        elsif resume
            raise IO::Error.new(D::Lost)
        end

        if !File.info?(path: portable, follow_symlinks: false)
            if resume && !persistentHost?
                raise IO::Error.new(D::Lost)
            end

            View.ask(text: D::Wrap, warning: false)

            if Ism.getUserAgreement
                phrase = Transaction.secret(label: D::Password)

                unless phrase.size >= D::Minimum && !phrase.matches(other: password) && Transaction.confirm(password: phrase)
                    raise IO::Error.new(D::InvalidPassword)
                end

                protectedKey = seed.access { |material| credential(password: phrase, data: material, opening: false).as(Bytes) }

                phrase.close

                Integrity.recoveryWrite(path: portable, content: protectedKey.hexstring)
            elsif !persistentHost?
                raise IO::Error.new(D::Lost)
            end
        else
            phrase = Transaction.secret(label: D::Password)

            if phrase.matches(other: password)
                raise IO::Error.new(D::InvalidPassword)
            end

            unlocked = credential(password: phrase, data: Integrity.recoveryRead(path: portable).hexbytes, opening: true).as(Core::Memory::Secret)

            unless unlocked.matches(other: seed)
                raise IO::Error.new(D::KeyFailure)
            end
        end

        unlocked.try(&.close)
        seed.close
        copyHistory(source: root, destination: path, target: target, key: key, head: head)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        phrase.try(&.close)
        seed.try(&.close)
        unlocked.try(&.close)
    end

    private def self.persistentHost?
        row = Mount.mountInfo.lines.map(&.split).select { |fields| fields[4] == "/" }.last

        D::SafeTypes.includes?(row[row.index("-").not_nil! + 1]) && !Mount.mountInfo.lines.any? { |line| Storage::Default::State.starts_with?(line.split[4] + "/") }
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.copyHistory(source, destination, target, key, head)
        cursor = head

        until cursor.empty?
            entry = verified(directory: source, target: target, key: key, digest: cursor)
            name = D::Event + cursor

            Integrity.recoveryWrite(path: File.join(destination, name), content: Integrity.recoveryRead(path: File.join(source, name)))

            if head == cursor
                snapshot = D::Snapshot + entry[:snapshot]

                Integrity.recoveryWrite(path: File.join(destination, snapshot), content: Integrity.recoveryRead(path: File.join(source, snapshot)))
            end

            cursor = entry[:parent]
        end

        load(directory: destination, target: target, key: key, head: head, complete: true)
        Integrity.recoveryWrite(path: File.join(destination, D::Head), content: head)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.restore(target)
        root = home(target: target)
        path = location(target: target)

        if root == path || File.info?(path: root, follow_symlinks: false) || !File.info?(path: File.join(path, D::Head), follow_symlinks: false)
            return
        end

        unless STDIN.tty? && STDOUT.tty? && Ism.hostSettings.storageRecovery != Policy::Off
            raise IO::Error.new(D::Lost)
        end

        Integrity.recoveryDirectory(path: path)

        phrase = Transaction.secret(label: D::Password)
        seed = credential(password: phrase, data: Integrity.recoveryRead(path: File.join(path, D::Portable)).hexbytes, opening: true).as(Core::Memory::Secret)
        key = Signature.publicKey(seed: seed, retain: true)
        head = Integrity.recoveryRead(path: File.join(path, D::Head))
        state, entry = load(directory: path, target: target, key: key, head: head, complete: true)
        journal = state[Storage::Default::Journal]? || raise IO::Error.new(D::Lost)

        unless journal[D::Mode] == D::Hardware && journal[D::Location] == path && index && anchor == expected(previous: entry[:previous], digest: head)
            raise IO::Error.new(D::Lost)
        end

        medium(path: path, disk: journal["disk"])
        Integrity.recoveryDirectory(path: root, create: true)
        Integrity.recoveryKey(directory: File.join(root, D::Identity), imported: seed).close
        seed.close
        copyHistory(source: path, destination: root, target: target, key: key, head: head)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        phrase.try(&.close)
        seed.try(&.close)
    end
end
