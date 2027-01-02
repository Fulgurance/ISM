module ISM::Integrity

    alias Entry = Software::Information::InstalledFile
    alias Package = Software::Information

    def self.root
        File.realpath(Ism.hostSettings.targetPath)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.native
        File.join(root, Default::State, Default::Native)
    rescue failure
        ISM::Error.propagate(failure)
    end

    @@mounts = Hash(String, String).new

    private def self.bootstrap
        target = root
        registered = Storage::Registry.read(target: target, name: Storage::Default::ActiveFile)
        mount = registered.try(&.["/"]?) || (@@mounts[target] ||= Storage::Discovery.mounts(root: target).fetch("/", String.new))
        id = Digest::SHA256.hexdigest({target, mount}.to_json)

        File.join("/", Default::State, Default::Bootstrap + id)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Every ancestor of a private identity must be controlled by root.
    private def self.protectedDirectory(path : String, create = false)
        current = "/"

        path.split('/', remove_empty: true).each do |part|
            current = File.join(current, part)

            if create && !File.info?(current, follow_symlinks: false)
                mode = current == path || current.ends_with?("/" + Default::State) ? 0o700 : 0o755

                Dir.mkdir(path: current, mode: mode)
            end

            info = File.info(path: current, follow_symlinks: false)

            unless info.directory? && info.owner_id == "0" && info.permissions.value & 0o022 == 0
                raise IO::Error.new(Default::Unsafe % current)
            end
        end

        path
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.syncDirectory(directory)
        File.open(filename: directory) { |file| file.fsync }
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.atomic(path, data, mode = 0o600)
        directory = File.dirname(path)

        File.tempfile(prefix: Default::Temporary, suffix: nil, dir: directory) do |file|
            if data.is_a?(Bytes)
                file.sync = true
            end

            file.write(data.to_slice)
            file.flush
            file.chmod(permissions: mode)
            file.fsync
            file.close
            File.rename(old_filename: file.path, new_filename: path)
            syncDirectory(directory: directory)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.createIdentity(directory)
        protectedDirectory(path: directory, create: true)

        if !Dir.empty?(directory)
            raise IO::Error.new(Default::Secret)
        end

        seed = ISM::Core::Memory::Secret.generate(size: Default::SeedBytes)

        seed.access { |bytes| atomic(path: File.join(directory, Default::Key), data: bytes) }
        atomic(path: File.join(directory, Default::Public), data: Signing.publicKey(seed: seed).hexstring)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        seed.try(&.close)
    end

    private def self.seed(directory)
        path = File.join(directory, Default::Key)
        info = File.info(path: path, follow_symlinks: false)

        unless info.file? && info.owner_id == "0" && info.permissions.value == 0o600 && info.size == Default::SeedBytes
            raise IO::Error.new(Default::Secret)
        end

        ISM::Core::Memory::Secret.load(path: path, size: Default::SeedBytes)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.vault(create = false)
        directory = native

        if root != "/" && !File.info?(directory, follow_symlinks: false)
            directory = bootstrap
        end

        unless File.info?(directory, follow_symlinks: false)
            unless create
                raise IO::Error.new(Default::Secret)
            end

            createIdentity(directory: directory)
            protectedDirectory(path: File.join(directory, Default::Heads), create: true)
        end

        protectedDirectory(path: File.join(directory, Default::Heads))

        if directory != native && !File.file?(File.join(directory, Default::Key))
            raise IO::Error.new(Default::Secret)
        end

        directory
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.identity(path)
        folder = File.dirname(File.expand_path(path))
        prefix = File.join(root, Path::InstalledSoftwaresDirectory).rstrip('/') + "/"
        relative = folder.lchop(prefix)

        unless folder.starts_with?(prefix) && relative.split('/').size == 3 && File.basename(path) == Filename::Information &&
               File.realpath(folder) == folder
            raise IO::Error.new(Default::Unsafe % folder)
        end

        relative
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.head(directory, package)
        File.join(directory, Default::Heads, Digest::SHA256.hexdigest(package))
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.read(path)
        PatchInformation.readRegular(path: path)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.checkBundle(directory, package, content, body, signature, accepted)
        digest = Digest::SHA256.hexdigest(body)

        unless accepted.ends_with?(" " + digest)
            raise IO::Error.new(Default::Untrusted % package)
        end

        signer = signingDirectory(directory: directory)
        publicKey = read(path: File.join(signer, Default::Public))

        valid = Signing.valid?(publicKey: publicKey.hexbytes, message: body, signature: signature)

        if signer != directory && !valid
            publicKey = read(path: File.join(directory, Default::Public))
            valid = Signing.valid?(publicKey: publicKey.hexbytes, message: body, signature: signature)
        end

        unless valid
            raise IO::Error.new(Default::Untrusted % package)
        end

        record = Manifest.fromData(content: body, source: Default::Evidence)

        unless record.package == package && record.format == Default::Format && record.signer == Digest::SHA256.hexdigest(publicKey) &&
               accepted == "#{record.generation} #{digest}" && record.information == Digest::SHA512.hexdigest(content)
            raise IO::Error.new(Default::Untrusted % package)
        end

        record
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.interrupted?(directory)
        File.exists?(File.join(directory, Default::Journal)) || File.exists?(File.join(directory, Default::Retiring))
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.authenticate(path : String, content : String)
        package = identity(path: path)
        folder = File.dirname(path)
        body = read(path: File.join(folder, Default::Evidence))
        signature = read(path: File.join(folder, Default::Signature))

        Core::Security.runAsSuperUser(propagate: true) do
            directory = vault

            if interrupted?(directory: directory)
                raise IO::Error.new(Default::Interrupted)
            end

            accepted = read(path: head(directory: directory, package: package))

            checkBundle(directory: directory, package: package, content: content, body: body, signature: signature, accepted: accepted)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.observed(targetPath, entry, links = nil, output = nil, binaries = nil)
        logical = entry.path
        path = File.join(targetPath, logical.lchop('/'))

        unless logical.starts_with?('/') && logical != "/" && File.expand_path(path) == path
            raise IO::Error.new(Default::Unsafe % logical)
        end

        resolved = File.realpath(File.dirname(path))
        protectedPath = File.join(targetPath, Default::State)
        actual = File.join(resolved, File.basename(path))
        database = File.join(targetPath, Path::InstalledSoftwaresDirectory).rstrip('/')

        unless actual != database && !actual.starts_with?(database + "/") &&
               actual != protectedPath && !actual.starts_with?(protectedPath + "/") &&
               (resolved == targetPath || resolved.starts_with?(targetPath.rstrip('/') + "/"))
            raise IO::Error.new(Default::Unsafe % logical)
        end

        result = capture(logical: logical, path: actual, links: links, output: output, binaries: binaries)

        unless File.realpath(File.dirname(path)) == resolved
            raise IO::Error.new(Default::Changed % logical)
        end

        result
    rescue missing : File::NotFoundError
        if resolved
            raise IO::Error.new(Default::Changed % logical)
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    # A metadata-only update may never replace a previously authenticated content hash.
    private def self.matches?(entry, actual, metadata)
        unless actual
            return entry.kind == Default::Missing
        end

        entry.checksum == actual.checksum && entry.kind == actual.kind &&
            (metadata ? (entry.owner == actual.owner && entry.group == actual.group && entry.mode == actual.mode &&
                         entry.attributes == actual.attributes) : transitionAllowed?(entry: entry, actual: actual))
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.differences(software : Package, metadata = true)
        path = software.installedFilePath
        record = authenticate(path: path, content: read(path: path))
        targetPath = root

        Core::Security.runAsSuperUser(propagate: true) do
            validateObjects(record: record, directory: vault)
            compare(files: record.files, targetPath: targetPath, metadata: metadata)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
