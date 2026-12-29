module ISM::Integrity

    # Retain the verified payload until all three files and the protected head are durable.
    private def self.commit(directory, package, content, body, signature, accepted, previous)
        marker = File.join(directory, Default::Journal)
        location = head(directory: directory, package: package)
        current = File.file?(location) ? read(path: location) : String.new

        unless current == previous || current == accepted
            raise IO::Error.new(Default::Untrusted % package)
        end

        record = checkBundle(directory: directory, package: package, content: content, body: body, signature: signature, accepted: accepted)
        folder = File.join(root, Path::InstalledSoftwaresDirectory, package)
        path = File.join(folder, Filename::Information)

        unless identity(path: path) == package && record.previous == previous
            raise IO::Error.new(Default::Unsafe % package)
        end

        targetPath = root

        validateObjects(record: record, directory: directory)

        if changed = compare(files: record.files, targetPath: targetPath, metadata: true).first?
            raise IO::Error.new(Default::Changed % changed)
        end

        unless File.exists?(marker)
            payload = {package, content, body, signature, accepted, previous}.to_json

            atomic(path: marker, data: payload)
        end

        # Pin the validated destination across all renames.
        File.open(filename: folder) do |handle|
            pinned = File.join(Default::Descriptors, handle.fd.to_s)

            unless File.realpath(pinned) == folder
                raise IO::Error.new(Default::Unsafe % folder)
            end

            atomic(path: File.join(pinned, Default::Evidence), data: body, mode: 0o644)
            atomic(path: File.join(pinned, Default::Signature), data: signature, mode: 0o644)
            atomic(path: File.join(pinned, Filename::Information), data: content, mode: 0o644)
        end

        unless read(path: path) == content && read(path: File.join(folder, Default::Evidence)) == body &&
               read(path: File.join(folder, Default::Signature)) == signature
            raise IO::Error.new(Default::Untrusted % package)
        end

        if directory != native
            history = protectedDirectory(path: File.join(directory, Default::History), create: true)
            receipt = File.join(history, Digest::SHA256.hexdigest(body))

            atomic(path: receipt, data: {content, body, signature}.to_json)
        end

        atomic(path: location, data: accepted)
        File.delete(path: marker)
        syncDirectory(directory: directory)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.recover
        Core::Security.runAsSuperUser(propagate: true) do
            if File.directory?(native) || (root != "/" && File.directory?(bootstrap))
                directory = vault
                marker = File.join(directory, Default::Journal)
                retirement = File.join(directory, Default::Retiring)

                if File.exists?(retirement)
                    entries = Array(String).from_json(read(path: retirement))

                    unless entries.size == 2
                        raise IO::Error.new(Default::Interrupted)
                    end

                    finishRetirement(directory: directory, package: entries.first, previous: entries.last)
                end

                if File.exists?(marker)
                    values = Array(String).from_json(read(path: marker))

                    unless values.size == 6
                        raise IO::Error.new(Default::Interrupted)
                    end

                    commit(directory: directory, package: values[0], content: values[1], body: values[2],
                           signature: values[3], accepted: values[4], previous: values[5])
                end

                if directory != native && File.file?(File.join(directory, Default::Transfer))
                    resumeHandoff(directory: directory)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.publish(software : Package, transition = false, preserveInformation = false)
        path = software.installedFilePath
        folder = File.dirname(path)

        Dir.mkdir_p(path: folder)

        package = identity(path: path)
        content = software.informationText
        targetPath = root

        Core::Security.runAsSuperUser(propagate: true) do
            directory = vault(create: !File.exists?(path))
            location = head(directory: directory, package: package)
            previous = File.file?(location) ? read(path: location) : String.new

            if interrupted?(directory: directory)
                raise IO::Error.new(Default::Interrupted)
            end

            history = software.protectionHistory
            grants = software.compilationGrants

            if File.exists?(path)
                original = read(path: path)
                prior = authenticate(path: path, content: original)

                if transition || preserveInformation
                    history = prior.protections
                    grants = prior.compilationGrants
                end

                if preserveInformation
                    content = original
                    software.installedFiles = prior.files
                end
            elsif !previous.empty? && !previous.ends_with?(Default::Retired)
                raise IO::Error.new(Default::Invalid % package)
            end

            current = previous.empty? ? 0_u64 : previous.partition(' ').first.to_u64
            record = Manifest.new
            record.protections = history
            record.compilationGrants = grants
            record.format = Default::Format
            record.package = package
            record.generation = (current + 1_u64).to_s
            record.previous = previous
            record.information = Digest::SHA512.hexdigest(content)
            record.installationPass = software.getEnabledPass
            record.stage = stage(directory: directory)
            record.files = software.installedFiles
            record.securityMap = mapDigest(software: software, directory: directory)
            software.authenticatedMap = record.securityMap
            signer = signingDirectory(directory: directory)
            record.signer = Digest::SHA256.hexdigest(read(path: File.join(signer, Default::Public)))
            seen = Set(String).new
            links = Hash(String, String).new

            record.files.each do |entry|
                if entry.installationPass.to_s.strip.empty? || !seen.add?(entry.path)
                    raise IO::Error.new(Default::Invalid % entry.path)
                end

                actual = observed(targetPath: targetPath, entry: entry, links: links, binaries: record.binarySecurity)

                if actual && entry.kind.empty? && entry.checksum == actual.checksum
                    entry.kind = actual.kind
                    entry.owner = actual.owner
                    entry.group = actual.group
                    entry.mode = actual.mode
                    entry.attributes = actual.attributes
                elsif !matches?(entry: entry, actual: actual, metadata: !transition)
                    raise IO::Error.new(Default::Changed % entry.path)
                elsif transition && actual
                    entry.owner = actual.owner
                    entry.group = actual.group
                    entry.mode = actual.mode
                    entry.attributes = actual.attributes
                end
            end

            relationships = groups(links: links)

            record.files.each do |entry|
                group = relationships.fetch(entry.path, String.new)

                if preserveInformation && entry.hardLink != group
                    raise IO::Error.new(Default::Changed % entry.path)
                end

                entry.hardLink = group
            end

            body = record.toData
            signature = Signing.sign(seed: seed(directory: signer), message: body)
            accepted = "#{record.generation} #{Digest::SHA256.hexdigest(body)}"

            commit(directory: directory, package: package, content: content, body: body, signature: signature,
                   accepted: accepted, previous: previous)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.finishRetirement(directory, package, previous)
        folder = File.join(root, Path::InstalledSoftwaresDirectory, package)
        path = File.join(folder, Filename::Information)
        location = head(directory: directory, package: package)
        accepted = read(path: location)
        retired = "#{previous.partition(' ').first.to_u64} #{Default::Retired}"

        unless identity(path: path) == package && (accepted == previous || accepted == retired)
            raise IO::Error.new(Default::Untrusted % package)
        end

        atomic(path: location, data: retired)

        File.open(filename: folder) do |handle|
            pinned = File.join(Default::Descriptors, handle.fd.to_s)

            unless File.realpath(pinned) == folder
                raise IO::Error.new(Default::Unsafe % folder)
            end

            [Default::Signature, Default::Evidence, Filename::Information].each do |name|
                File.delete?(path: File.join(pinned, name))
            end

            handle.fsync
        end

        File.delete(path: File.join(directory, Default::Retiring))
        syncDirectory(directory: directory)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.retire(software : Package)
        path = software.installedFilePath
        package = identity(path: path)

        authenticate(path: path, content: read(path: path))

        Core::Security.runAsSuperUser(propagate: true) do
            directory = vault
            previous = read(path: head(directory: directory, package: package))

            atomic(path: File.join(directory, Default::Retiring), data: {package, previous}.to_json)
            finishRetirement(directory: directory, package: package, previous: previous)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.retired?(path)
        package = identity(path: path)

        Core::Security.runAsSuperUser(propagate: true) do
            directory = vault
            location = head(directory: directory, package: package)

            File.file?(location) && read(path: location).ends_with?(Default::Retired)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.checkInventory(softwares)
        Core::Security.runAsSuperUser(propagate: true) do
            if !softwares.empty? || File.directory?(native) || (root != "/" && File.directory?(bootstrap))
                directory = vault

                if interrupted?(directory: directory) || File.file?(File.join(directory, Default::Transfer))
                    raise IO::Error.new(Default::Interrupted)
                end

                expected = softwares.map { |software| Digest::SHA256.hexdigest(identity(path: software.installedFilePath)) }.to_set
                folder = File.join(directory, Default::Heads)

                Dir.each_child(folder) do |name|
                    unless expected.includes?(name) || name.starts_with?(Default::Temporary) || read(path: File.join(folder, name)).ends_with?(Default::Retired)
                        raise IO::Error.new(Default::Invalid % name)
                    end
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
