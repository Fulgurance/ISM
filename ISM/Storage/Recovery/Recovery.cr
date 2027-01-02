module ISM::Storage::Recovery

    alias Policy = ISM::Core::Security::Policy::Default
    alias Fields = Hash(String, String)
    alias State = Hash(String, Fields)
    alias Signature = ISM::Integrity::Signing
    alias Entry = NamedTuple(target: String, number: Int32, parent: String, operation: String, snapshot: String, previous: String)
    alias Envelope = NamedTuple(body: String, signature: String)

    def self.validatePath(path)
        unless path == Policy::Auto || (D::PathPattern.matches?(path) && File.expand_path(path) == path && path.bytesize <= 1024)
            raise ArgumentError.new(D::Missing)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.identifier(target)
        Digest::SHA256.hexdigest(target)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.home(target)
        File.join(Storage::Default::State, identifier(target: target))
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.verified(directory, target, key, digest)
        unless D::Hex.matches?(digest)
            raise IO::Error.new(D::Changed)
        end

        data = Integrity.recoveryRead(path: File.join(directory, D::Event + digest))

        unless Digest::SHA256.hexdigest(data) == digest
            raise IO::Error.new(D::Changed)
        end

        envelope = Envelope.from_json(data)

        unless Signature.valid?(publicKey: key, message: D::Domain + envelope[:body], signature: envelope[:signature])
            raise IO::Error.new(D::Changed)
        end

        entry = Entry.from_json(envelope[:body])

        unless entry[:target] == target && entry[:number].in?(1..D::Events) && D::Hex.matches?(entry[:snapshot])
            raise IO::Error.new(D::Changed)
        end

        entry
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.load(directory, target, key, head, complete = false)
        entry = verified(directory: directory, target: target, key: key, digest: head)
        snapshot = Integrity.recoveryRead(path: File.join(directory, D::Snapshot + entry[:snapshot]))

        unless Digest::SHA256.hexdigest(snapshot) == entry[:snapshot]
            raise IO::Error.new(D::Changed)
        end

        if complete
            cursor = entry

            while cursor[:number] > 1
                parent = verified(directory: directory, target: target, key: key, digest: cursor[:parent])

                unless parent[:number] == cursor[:number] - 1
                    raise IO::Error.new(D::Changed)
                end

                cursor = parent
            end

            unless cursor[:parent].empty?
                raise IO::Error.new(D::Changed)
            end
        end

        {State.from_json(snapshot), entry}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.current(target, complete = false)
        root = home(target: target)

        unless File.info?(path: root, follow_symlinks: false)
            if D::Records.any? { |name| File.info?(path: Registry.file(target: target, name: name), follow_symlinks: false) }
                raise IO::Error.new(D::Lost)
            end

            return {State.new, "", 0}
        end

        Integrity.recoveryDirectory(path: root)
        Integrity.recoveryDirectory(path: File.join(root, D::Identity))

        if File.info?(path: File.join(root, D::Staging), follow_symlinks: false)
            raise IO::Error.new(D::Changed)
        end

        head = Integrity.recoveryRead(path: File.join(root, D::Head))
        key = Integrity.recoveryRead(path: File.join(root, D::Identity, Integrity::Default::Public)).hexbytes
        state, entry = load(directory: root, target: target, key: key, head: head, complete: complete)

        if !entry[:previous].empty? && anchor != expected(previous: entry[:previous], digest: head)
            raise IO::Error.new(D::Changed)
        end

        if journal = state[Storage::Default::Journal]?
            if journal[D::Mode]? == D::Hardware && entry[:previous].empty?
                raise IO::Error.new(D::Changed)
            end

            if reference = journal[D::Temporary]?
                unless D::Hex.matches?(reference) && journal["boot"] == File.read(D::Boot).strip
                    raise IO::Error.new(D::Lost)
                end

                Integrity.recoveryDirectory(path: D::Session)

                temporary = Integrity.recoveryRead(path: File.join(D::Session, reference))

                unless Digest::SHA256.hexdigest(temporary) == reference
                    raise IO::Error.new(D::Changed)
                end

                state[Storage::Default::Journal] = Fields.from_json(temporary)
            end
        end

        {state, head, entry[:number]}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.publish(target, operation, &)
        root = home(target: target)
        state, parent, number = current(target: target)
        previous = state[Storage::Default::Journal]?

        yield state

        journal = state[Storage::Default::Journal]? || previous
        if active = state[Storage::Default::Journal]?
            if active[D::Mode]? == Policy::Off
                temporary = active.to_json
                reference = Digest::SHA256.hexdigest(temporary)

                Integrity.recoveryDirectory(path: D::Session, create: true)
                Integrity.recoveryWrite(path: File.join(D::Session, reference), content: temporary)

                state[Storage::Default::Journal] = {D::Temporary => reference, "boot" => active["boot"]}
                operation = Storage::Default::Journal
            end
        end

        hardware = journal.try(&.[D::Mode]?) == D::Hardware
        before = hardware ? anchor : ""
        snapshot = state.to_json
        hash = Digest::SHA256.hexdigest(snapshot)
        body = {target: target, number: number + 1, parent: parent, operation: operation, snapshot: hash, previous: before}.to_json

        if number >= D::Events || snapshot.bytesize > D::Maximum
            raise IO::Error.new(D::Changed)
        end

        Integrity.recoveryDirectory(path: root, create: true)
        seed = Integrity.recoveryKey(directory: File.join(root, D::Identity))
        key = Signature.publicKey(seed: seed, retain: true)
        event = {body: body, signature: Signature.sign(seed: seed, message: D::Domain + body)}.to_json
        digest = Digest::SHA256.hexdigest(event)
        locations = [root]

        if external = journal.try(&.[D::Location]?)
            confirmMedium(journal: journal.not_nil!)

            unless external == root
                locations << external
            end
        end

        locations.each do |directory|
            if directory != root && journal
                confirmMedium(journal: journal)
            end

            Integrity.recoveryWrite(path: File.join(directory, D::Snapshot + hash), content: snapshot)
            Integrity.recoveryWrite(path: File.join(directory, D::Event + digest), content: event)
            load(directory: directory, target: target, key: key, head: digest)
        end

        marker = File.join(root, D::Staging)

        if hardware
            Integrity.recoveryWrite(path: marker, content: digest)
            advance(previous: before, digest: digest)
        end

        locations.reverse_each do |directory|
            Integrity.recoveryWrite(path: File.join(directory, D::Head), content: digest)
        end

        if journal
            confirmMedium(journal: journal)
        end

        if hardware
            File.delete(path: marker)
            File.open(filename: root) { |directory| directory.fsync }
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        seed.try(&.close)
    end
end
