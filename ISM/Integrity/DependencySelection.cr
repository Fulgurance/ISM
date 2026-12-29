module ISM::Integrity

    alias DependencySelection = Tuple(String, Array(Entry))

    private def self.dependencyLink(entry)
        target = File.readlink(File.join(root, entry.path.lchop('/')))

        unless entry.checksum == Default::LinkSha + Digest::SHA512.hexdigest(target)
            raise IO::Error.new(Default::Changed % entry.path)
        end

        target
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Inspect only authenticated copies. Supply short relative names to the ELF reader.
    private def self.runtimeNames(entries, workspace)
        targets = Set(String).new
        objects = Array(String).new

        entries.each_with_index do |entry, index|
            if entry.kind == File::Type::Symlink.to_s
                if Default::SharedObject.matches?(entry.path)
                    targets << File.basename(dependencyLink(entry: entry))
                end
            elsif entry.kind == File::Type::File.to_s && (entry.mode.to_i(8) & 0o111 != 0 || Default::SharedObject.matches?(entry.path))
                withVerifiedFile(entry: entry) do |io|
                    header = Bytes.new(Core::LibraryDependencies::Default::ElfMagic.size)

                    if io.read_fully?(header) && header == Core::LibraryDependencies::Default::ElfMagic
                        name = index.to_s

                        io.rewind
                        File.open(filename: File.join(workspace, name), mode: "w") { |output| IO.copy(src: io, dst: output) }
                        objects << name
                    end
                end
            end
        end

        objects.each_slice(64) do |batch|
            details = imageCommand(tool: Default::ElfReader, arguments: ["-dW"] + batch, directory: workspace)

            details.scan(Default::ImageNeeded) { |match| targets << match[1] }
            batch.each { |name| File.delete(path: File.join(workspace, name)) }
        end

        targets
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Recompute the runtime closure on each invocation, even with warm mappings.
    private def self.selections(consumer, direct, indirect, workspace)
        selected = Array(DependencySelection).new
        needed = Set(String).new
        seen = Set(String).new
        paths = Hash(String, String).new
        providers = direct + indirect
        architecture = Core::Linux::System.architecture

        loop do
            count = needed.size
            selected.clear

            providers.each do |provider|
                path = provider.installedFilePath
                evidence = authenticate(path: path, content: read(path: path))
                immediate = direct.includes?(provider)
                wanted = evidence.files.map(&.path).select { |item| needed.includes?(File.basename(item)) }.to_set
                entries = selectedResources(consumer: consumer, provider: provider, record: evidence, direct: immediate, needed: wanted).sort_by(&.path)

                if entries.empty?
                    next
                end

                unless indirect.empty?
                    fresh = entries.select { |entry| seen.add?({provider.fullVersionName, entry.path}.to_json) }

                    needed.concat(runtimeNames(entries: fresh, workspace: workspace))
                end

                binding = {Default::ImagePolicyVersion, architecture, evidence.package, evidence.generation,
                           evidence.installationPass, evidence.signer, evidence.information, evidence.securityMap,
                           entries.map(&.toData)}.to_json

                selected << {Digest::SHA256.hexdigest(binding), entries}
            end

            if count == needed.size
                break
            end
        end

        selected.each do |_, entries|
            checkResources(entries: entries)

            entries.each do |entry|
                path = entry.path

                unless path.starts_with?('/') && path != "/" && File.expand_path(path) == path && !path.includes?('\0')
                    raise IO::Error.new(Default::Unsafe % path)
                end

                if prior = paths[path]?
                    unless prior == File::Type::Directory.to_s && entry.kind == prior
                        raise IO::Error.new(Default::ImageCollision % path)
                    end
                end

                paths[path] = entry.kind
            end
        end

        paths.each_key do |path|
            parent = File.dirname(path)

            while parent != "/"
                if paths.has_key?(parent) && paths[parent] != File::Type::Directory.to_s
                    raise IO::Error.new(Default::ImageCollision % parent)
                end

                parent = File.dirname(parent)
            end
        end

        selected.sort_by(&.[0])
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.materialise(tree, entries, seal = false)
        Default::MountPoints.each do |directory|
            Dir.mkdir_p(path: File.join(tree, directory))
        end

        entries.sort_by(&.path).each do |entry|
            path = File.join(tree, entry.path.lchop('/'))

            Dir.mkdir_p(path: File.dirname(path))

            case entry.kind
            when File::Type::File.to_s
                if !entry.hardLink.empty? && entry.hardLink != entry.path
                    File.link(old_path: File.join(tree, entry.hardLink.lchop('/')), new_path: path)
                else
                    withVerifiedFile(entry: entry) do |input|
                        File.open(filename: path, mode: "w") { |output| IO.copy(src: input, dst: output) }
                    end

                    File.chmod(path: path, permissions: entry.mode.to_i(8) & 0o555)

                    if seal
                        File.open(filename: path) do |file|
                            Core::Linux::FsVerity.enable(file: file)

                            expected = entry.distributedChecksum || entry.checksum

                            unless Default::Sha + Digest::SHA512.hexdigest(file) == expected
                                raise IO::Error.new(Default::Changed % entry.path)
                            end

                            file.fsync
                        end
                    end
                end
            when File::Type::Directory.to_s
                Dir.mkdir_p(path: path)
            when File::Type::Symlink.to_s
                File.symlink(old_path: dependencyLink(entry: entry), new_path: path)
            else
                raise IO::Error.new(Default::Unsafe % path)
            end
        end

        unless seal
            projectMetadata(tree: tree, entries: entries)
            verifyProjection(tree: tree, entries: entries)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
