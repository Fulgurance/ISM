module ISM::Core::TaskProgram

    # One atomic record per role. Authenticate even stale records before replacing them.
    private def self.identity(name)
        compiler = Worker.compilerIdentity
        inputs = {Default::Domain, name, Default::Sources[name], flags(name: name), manifest,
                  Crystal::DESCRIPTION, compiler, TaskWorkspace::Default::Environment}

        Digest::SHA512.hexdigest(inputs.to_json)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.privateFile(path)
        info = File.info(path: path, follow_symlinks: false)

        unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o7777) == 0o600
            raise IO::Error.new(Default::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.lock
        TaskWorkspace.prepareBase

        directory = Default::Directory

        unless File.info?(path: directory, follow_symlinks: false)
            Dir.mkdir(path: directory, mode: 0o700)
        end

        info = File.info(path: directory, follow_symlinks: false)

        unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o7777) == 0o700
            raise IO::Error.new(Default::Invalid)
        end

        handle = File.open(filename: directory)
        handle.close_on_exec = true

        if LibC.flock(handle.fd, LibC::FlockOp.new(6)) != 0
            error = Errno.value

            handle.close

            if error == Errno::EAGAIN
                return nil
            end

            raise IO::Error.from_os_error(message: Default::Invalid, os_error: error)
        end

        handle
    rescue failure
        handle.try(&.close)
        ISM::Error.propagate(failure)
    end

    private def self.secret
        path = File.join(Default::Directory, Default::Identity)

        unless File.info?(path: path, follow_symlinks: false)
            unless Dir.empty?(Default::Directory)
                raise IO::Error.new(Default::Invalid)
            end

            seed = ISM::Core::Memory::Secret.generate(size: Integrity::Default::SeedBytes)

            begin
                File.tempfile(dir: Default::Directory) do |file|
                    file.chmod(0o600)
                    file.sync = true

                    seed.access { |material| file.write(material) }
                    file.fsync
                    File.rename(old_filename: file.path, new_filename: path)
                end
            ensure
                seed.close
            end
        end

        privateFile(path: path)

        unless File.size(path) == Integrity::Default::SeedBytes
            raise IO::Error.new(Default::Invalid)
        end

        ISM::Core::Memory::Secret.load(path: path, size: Integrity::Default::SeedBytes)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.message(name, key, digest)
        {Default::Domain, name, key, digest}.to_json
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.verified(path, name, key, publicKey)
        unless File.info?(path: path, follow_symlinks: false)
            return nil
        end

        privateFile(path: path)

        file = File.open(filename: path)

        unless (file.size - Default::Header * 2).in?(Hardening::Default::Header..Hardening::Default::MaxSize)
            raise IO::Error.new(Default::Invalid)
        end

        record = file.read_string(Default::Header)
        signature = file.read_string(Default::Header)
        digest = Digest::SHA512.new.update(file).hexfinal
        payload = message(name: name, key: record, digest: digest)

        unless Integrity::Signing.valid?(publicKey: publicKey, message: payload, signature: signature)
            raise IO::Error.new(Default::Invalid)
        end

        if record != key
            file.close
            return nil
        end

        file.seek(offset: Default::Header * 2)
        {file, digest}
    rescue failure
        file.try(&.close)
        ISM::Error.propagate(failure)
    end

    private def self.publish(path, name, key, binary, digest)
        signature = Integrity::Signing.sign(seed: secret, message: message(name: name, key: key, digest: digest))

        File.tempfile(dir: Default::Directory) do |file|
            file.chmod(0o600)
            file.print(key, signature)
            IO.copy(binary, file)
            file.fsync
            File.rename(old_filename: file.path, new_filename: path)
        ensure
            File.delete?(file.path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.acquire(name, validator)
        unless Default::Sources.has_key?(name)
            raise IO::Error.new(Default::Invalid)
        end

        guard = loop do
            handle = Security.runAsSuperUser(propagate: true) { lock }

            if handle
                break handle
            end

            sleep 100.milliseconds
        end

        begin
            path = File.join(Default::Directory, name)
            key = identity(name: name)
            publicKey = Security.runAsSuperUser(propagate: true) { Integrity::Signing.publicKey(seed: secret) }
            existing = Security.runAsSuperUser(propagate: true) do
                verified(path: path, name: name, key: key, publicKey: publicKey)
            end

            if existing
                return existing
            end

            verifySources
            compile(name: name, key: key, validator: validator) do |binary, digest|
                publish(path: path, name: name, key: key, binary: binary, digest: digest)
                verified(path: path, name: name, key: key, publicKey: publicKey) || raise IO::Error.new(Default::Invalid)
            end
        ensure
            guard.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
