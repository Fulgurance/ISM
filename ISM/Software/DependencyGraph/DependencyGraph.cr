module ISM
    class Software
        # A graph is an optional version index. Only live recipes supply dependencies.
        class DependencyGraph

            getter branches = 0
            getter versions = 0

            # Keep inactive options and pass requirements separate from the base list.
            def self.entries(software : Information)
                entries = (software.declaredDependencies + software.declaredBuildDependencies).map { |dependency| {"", dependency} }

                software.options.each do |option|
                    (option.declaredDependencies + option.declaredBuildDependencies).each do |dependency|
                        entries << {option.name, dependency}
                    end
                end
                return entries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Never evaluate a version expression supplied by a graph.
            def self.matches(available : AvailableSoftware, requirement : String)
                if available.versions.empty? || requirement.empty?
                    return available.versions
                elsif requirement.starts_with?('[') || requirement.includes?('>') || requirement.includes?('<')
                    return available.getVersionsByCondition(condition: requirement)
                end
                return available.versions.select { |entry| entry.version == requirement.lchop('=') }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.inventory(available : AvailableSoftware)
                return Core::Data.encodeScalar(available.versions.map { |entry| entry.version }.sort.join(","))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checksum(path : String)
                return Digest::SHA512.hexdigest(File.read(path))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # One release owns its direct branches. Consumers share them by reference.
            def generate(root : Information, source : String, destination : String)
                started = Time.instant
                checksum = DependencyGraph.checksum(source)
                old = Reader.load(destination)
                index = IO::Memory.new
                index << Default::Header
                @branches = 0
                @versions = 1
                seen = Set(Tuple(String, String)).new

                DependencyGraph.entries(root).each do |_, dependency|
                    if dependency.port.starts_with?(':')
                        next
                    end

                    key = {dependency.fullName, dependency.versionDescriptor}

                    unless seen.add?(key)
                        next
                    end

                    available = Ism.getAvailableSoftware(userEntry: key[0])
                    inventory = DependencyGraph.inventory(available)
                    row = Reader.branch(old[key]?)

                    if !row || row[0] != inventory
                        candidates = DependencyGraph.matches(available, key[1])
                        ordered = candidates.sort_by { |entry| entry.versionRank }.reverse!
                        row = {inventory, ordered.map(&.version).join(",")}
                    end

                    data = [key[0], key[1], row[0], row[1]].join("\t")
                    index.puts "#{data}\t#{Digest::SHA512.hexdigest(data)}"
                    if index.size > Default::Limit
                        raise ArgumentError.new(Default::TooLarge)
                    end

                    @branches += 1
                end
                if DependencyGraph.checksum(source) != checksum
                    raise IO::Error.new(Default::SourceChanged)
                end
                publish(destination, index)
                elapsed = (Time.instant - started).total_seconds.to_i
                Ism.playCalculationAnimation(text: Default::Status % {root.fullVersionName, @versions, @branches, elapsed})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def publish(destination : String, index : IO::Memory)
                existing = File.info?(destination, follow_symlinks: false)

                if existing
                    unless existing.file?
                        raise ArgumentError.new(Default::InvalidDestination)
                    end
                    File.open(destination) do |file|
                        if existing.size <= Default::Limit
                            header = file.gets_to_end
                        end
                        if header && header == index.to_s
                            return
                        end

                        valid = {Default::Header, Default::PreviousHeader}.any? do |signature|
                            file.rewind
                            existing.size >= signature.bytesize && file.read_string(signature.bytesize) == signature
                        end

                        unless valid
                            raise ArgumentError.new(Default::InvalidDestination)
                        end
                    end
                end

                temporary = File.tempfile(".graph-", ".tmp", dir: File.dirname(destination))

                begin
                    temporary.write(index.to_slice)
                    temporary.flush
                    temporary.chmod(existing ? existing.permissions : File::Permissions.new(0o644))
                    temporary.fsync
                    temporary.close
                    if existing
                        File.rename(temporary.path, destination)
                    else
                        # A concurrent creator must keep its file.
                        File.link(temporary.path, destination)
                    end
                ensure
                    temporary.close
                    File.delete?(temporary.path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
