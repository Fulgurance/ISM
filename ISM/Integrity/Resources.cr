module ISM::Integrity

    # Exceptions belong to the consumer and can only narrow an existing provider lookup.
    def self.declarations(consumer : Package)
        requests = Array(Tuple(String, String, String?)).new
        section = consumer.resources[Default::ResourceSection]?

        unless section
            return requests
        end

        error = Default::ResourceError % consumer.fullName
        rows = section.dup

        while !rows.empty?
            provider = rows.shift.match(Default::SoftwareField).try(&.[1])
            path = rows.shift?.try(&.match(Default::PathField)).try(&.[1])
            option = rows.first?.try(&.match(Default::OptionField)).try(&.[1])

            if option
                rows.shift

                unless consumer.optionExist(optionName: option)
                    raise ArgumentError.new(error)
                end
            end

            unless provider && Default::Provider.matches?(provider) && path && Default::ResourcePath.matches?(path) &&
                   File.expand_path(path) == path && !restricted?(path: path) && provider != consumer.fullName &&
                   !requests.includes?({provider, path, option})
                raise ArgumentError.new(error)
            end

            requests << {provider, path, option}
        end

        requests
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.beneath?(path, prefix)
        path == prefix || path.starts_with?(prefix + "/")
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.restricted?(path)
        Default::Forbidden.any? { |prefix| beneath?(path: path, prefix: prefix) }
    rescue failure
        ISM::Error.propagate(failure)
    end

    # The manager supplies an already resolved dependency edge. A transitive edge
    # contributes only specifically needed runtime libraries, never tool directories.
    def self.resources(consumer : Package, provider : Package, direct : Bool, needed = Set(String).new)
        path = provider.installedFilePath
        record = authenticate(path: path, content: read(path: path))

        selectedResources(consumer: consumer, provider: provider, record: record, direct: direct, needed: needed)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.selectedResources(consumer, provider, record, direct, needed)
        path = provider.installedFilePath

        if record.installationPass != provider.getEnabledPass
            raise IO::Error.new(Default::Invalid % path)
        end

        candidates = record.files.reject do |entry|
            restricted?(path: entry.path) || entry.generatedConfiguration || (entry.adoptedConfiguration && !entry.distributedChecksum) ||
                entry.kind == Default::Missing || (beneath?(path: entry.path, prefix: Default::Etc) && !entry.distributedChecksum)
        end

        extra = Array(String).new

        if direct
            declarations(consumer: consumer).each do |name, requested, option|
                if name != provider.fullName || (option && !consumer.option(optionName: option))
                    next
                end

                unless candidates.any? { |entry| beneath?(path: entry.path, prefix: requested) }
                    raise IO::Error.new(Default::ResourceError % requested)
                end

                extra << requested
            end
        end

        roots = Default::BuildRoots + extra

        selected = candidates.select do |entry|
            if direct
                roots.any? { |prefix| beneath?(path: entry.path, prefix: prefix) }
            else
                needed.includes?(entry.path) && Default::SharedObject.matches?(entry.path) &&
                    Default::RuntimeRoots.any? { |prefix| beneath?(path: entry.path, prefix: prefix) }
            end
        end

        links = Hash(String, String).new

        selected.each do |entry|
            if !entry.hardLink.empty? && !entry.distributedChecksum
                links[entry.path] = entry.hardLink
            end
        end

        visible = groups(links: links)

        selected.each do |entry|
            entry.hardLink = visible.fetch(entry.path, String.new)
        end

        selected
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.checkResources(entries : Array(Entry))
        Core::Security.runAsSuperUser(propagate: true) do
            paths = entries.reject(&.distributedChecksum)

            if changed = compare(files: paths, targetPath: root, metadata: true).first?
                raise IO::Error.new(Default::Changed % changed)
            end

            entries.each do |entry|
                if digest = entry.distributedChecksum
                    original(digest: digest.lchop(Default::Sha))
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Consumers receive verified bytes through a private temporary file. The
    # installation pathname is never reopened by the image writer.
    def self.withVerifiedFile(entry : Entry, &)
        file = File.tempfile(prefix: Default::Temporary, suffix: nil)

        begin
            File.delete(path: file.path)

            if digest = entry.distributedChecksum
                file << original(digest: digest.lchop(Default::Sha))
            else
                actual = observed(targetPath: root, entry: entry, output: file)

                unless entry.kind == File::Type::File.to_s && matches?(entry: entry, actual: actual, metadata: true)
                    raise IO::Error.new(Default::Changed % entry.path)
                end
            end

            file.rewind
            yield file
        ensure
            file.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
