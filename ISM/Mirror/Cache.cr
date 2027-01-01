class ISM::Mirror

    alias FS = Core::Linux::FsVerity
    alias Policy = Core::Security::Policy::Default

    def self.directory(path : String)
        current = "/"

        path.split('/', remove_empty: true).each do |part|
            current = File.join(current, part)

            unless File.info?(path: current, follow_symlinks: false)
                Dir.mkdir(path: current, mode: 0o755)
            end

            info = File.info(path: current, follow_symlinks: false)

            unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                raise IO::Error.new(Default::Unsafe % current)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.present?(path)
        if info = File.info?(path: path, follow_symlinks: false)
            unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o022).zero? && LibC.lstat(path, out raw) == 0 && raw.st_nlink == 1
                raise IO::Error.new(Default::Unsafe % path)
            end

            return true
        end

        false
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.publish(path, contents)
        directory = File.dirname(path)

        File.tempfile(dir: directory) do |file|
            file.print(contents)
            file.flush
            file.fsync
            File.rename(old_filename: file.path, new_filename: path)
        end

        File.open(filename: directory) { |handle| handle.fsync }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.lock(directory)
        path = File.join(directory, "lock")

        present?(path: path)

        file = File.open(filename: path, mode: "a", perm: 0o600)

        file.flock_exclusive(blocking: false)
        file
    rescue failure
        file.try(&.close)
        ISM::Error.propagate(failure)
    end

    def self.protection(settings)
        rules = Core::Security::Resolution.parse(data: settings.fallbackRules)
        decision = Core::Security::Resolution.resolve(name: Policy::Source, state: Policy::Required, rules: rules) do |method|
            if method == Policy::SealedSource && !FS.supported?(directory: Default::Cache)
                Default::Unavailable
            end
        end

        decision.selected.name
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.partial(job)
        entry = job.archive
        token = Digest::SHA512.hexdigest({job.authority, job.name, entry.owner, entry.size, entry.digest}.to_json)

        File.join(Default::Cache, ".partial-#{token}")
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.required(job)
        size = job.archive.size
        path = partial(job: job)

        if present?(path: File.join(Default::Cache, job.archive.digest))
            return 0_i64
        end

        used = present?(path: path) ? File.size(path) : 0_i64

        if used > size
            raise IO::Error.new(Default::Invalid % job.name)
        end

        size - used
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.openArchive(digest)
        path = File.join(Default::Cache, digest)
        proof = File.join(Default::State, digest)

        unless Default::DigestPattern.matches?(digest) && present?(path: path)
            raise IO::Error.new(Default::Failed)
        end

        file = File.open(filename: path)

        if present?(path: proof)
            FS.verify(file: file, expectedDigest: File.read(filename: proof))
        end

        file
    rescue failure
        file.try(&.close)
        ISM::Error.propagate(failure)
    end

    def self.verify(job, path, method, &)
        digest = job.archive.digest
        proof = File.join(Default::State, digest)
        final = File.join(Default::Cache, digest)
        cached = path == final

        unless present?(path: path) && File.size(path) == job.archive.size
            raise IO::Error.new(Default::Invalid % job.name)
        end

        File.open(filename: path) do |file|
            measured = FS.compilerProof(file: file)

            if cached && present?(path: proof)
                FS.verify(file: file, expectedDigest: File.read(filename: proof))
            end

            if !measured && method == Policy::SealedSource
                yield "Enabling fs-verity"

                measured = FS.enable(file: file).digest
                FS.verify(file: file, expectedDigest: measured)
            end

            yield "Verifying SHA-512"

            unless Digest::SHA512.new.update(file).hexfinal == digest
                raise IO::Error.new(Default::Invalid % job.name)
            end

            if measured && (!cached || !present?(path: proof))
                publish(path: proof, contents: measured)
            elsif !cached && !measured && present?(path: proof)
                raise IO::Error.new(Default::Unsafe % proof)
            end

            unless cached
                File.rename(old_filename: path, new_filename: final)
                File.open(filename: Default::Cache) { |handle| handle.fsync }
            end

            measured ? Policy::SealedSource : Policy::PlainSource
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
