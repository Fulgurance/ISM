module ISM
    class Software

        # A graph is an optional version index. Only live recipes supply dependencies.
        class DependencyGraph

            module Default

                Filename = "DependencyGraph.inf"
                Header = "FORMATVERSION\n    1\nINFORMATIONCHECKSUM\n    "
                Index = "INDEX"
                Branches = "BRANCHES"
                Node = "    id: "
                Port = "    port: "
                Name = "    name: "
                Version = "    version: "
                Checksum = "    checksum: "
                Locations = "    branches:"
                Option = "        option: "
                Offset = "        offset: "
                Length = "        length: "
                Target = "    software: "
                Requirement = "    requirement: "
                Candidates = "    candidates:"
                Limit = 32 * 1024 * 1024
                LineLimit = 4096
                BranchLimit = 1024 * 1024
                ReaderLimit = 16
                Inventory = "    versions: "
                TooLarge = "The graph exceeds the supported size."
                Invalid = "Invalid dependency graph."
                SourceChanged = "Information.inf changed during generation. Run the command again."
                InvalidDestination = "Choose a new output file or an existing dependency graph."
                Progress = "Calculating dependencies ... "
                Status = "%s  |  %d versions, %d branches  |  %ds"

            end

            getter branches = 0
            getter versions = 0

            # Keep inactive options and pass requirements separate from the base list.
            def self.entries(software : Information)
                entries = software.dependencies(unsorted: true).map { |dependency| {"", dependency} }
                software.options.each do |option|
                    option.dependencies(includeInstalled: true).each do |dependency|
                        entries << {option.name, dependency}
                    end
                end
                return entries
            end

            # Never evaluate a version expression supplied by a graph.
            def self.matches(available : AvailableSoftware, requirement : String)
                if available.versions.empty? || requirement.empty? || requirement == ">=0.0.0"
                    return available.versions
                elsif requirement.includes?('>') || requirement.includes?('<')
                    return available.getVersionsByCondition(condition: requirement)
                end
                return available.versions.select { |entry| entry.version == requirement.lchop('=') }
            end

            def self.inventory(available : AvailableSoftware)
                return Core::Data.encodeScalar(available.versions.map { |entry| entry.version }.sort.join(","))
            end

            def self.checksum(path : String)
                return Digest::SHA512.hexdigest(File.read(path))
            end

            # Traverse every reachable release once, including cycles and unpublished roots.
            def generate(root : Information, source : String, destination : String)
                started = Time.instant
                queue = [root]
                ids = {root.fullVersionName => 0}
                index = IO::Memory.new
                body = IO::Memory.new
                rootChecksum = DependencyGraph.checksum(path: source)
                index.puts "#{Default::Header}#{rootChecksum}"
                index.puts Default::Index
                @versions = 0
                @branches = 0

                while @versions < queue.size
                    current = queue[@versions]
                    checksum = @versions.zero? ? rootChecksum : DependencyGraph.checksum(path: current.filePath)
                    index.puts "#{Default::Node}#{@versions}"
                    index.puts "#{Default::Port}#{current.port}"
                    index.puts "#{Default::Name}#{current.name}"
                    index.puts "#{Default::Version}#{current.version}"
                    index.puts "#{Default::Checksum}#{checksum}"
                    index.puts Default::Locations
                    DependencyGraph.entries(software: current).each do |option, dependency|
                        offset = body.size
                        writeBranch(body: body, dependency: dependency, ids: ids, queue: queue)
                        if body.size - offset > Default::BranchLimit
                            raise ArgumentError.new(Default::TooLarge)
                        end
                        index.puts "#{Default::Option}#{Core::Data.encodeScalar(option)}"
                        index.puts "#{Default::Offset}#{offset}"
                        index.puts "#{Default::Length}#{body.size - offset}"
                        @branches += 1
                    end
                    @versions += 1
                    if index.size + body.size + 16 > Default::Limit
                        raise ArgumentError.new(Default::TooLarge)
                    end
                    elapsed = (Time.instant - started).total_seconds.to_i
                    Ism.playCalculationAnimation(text: Default::Status % {current.fullVersionName, @versions, @branches, elapsed})
                end
                index.puts Default::Branches
                if DependencyGraph.checksum(path: source) != rootChecksum
                    raise IO::Error.new(Default::SourceChanged)
                end
                publish(destination: destination, index: index, body: body)
            end

            private def writeBranch(body : IO, dependency : Dependency, ids : Hash(String, Int32), queue : Array(Information))
                available = Ism.getAvailableSoftware(userEntry: dependency.fullName)
                candidates = DependencyGraph.matches(available: available, requirement: dependency.versionDescriptor)
                body.puts "#{Default::Target}#{dependency.fullName}"
                body.puts "#{Default::Requirement}#{Core::Data.encodeScalar(dependency.versionDescriptor)}"
                body.puts "#{Default::Inventory}#{DependencyGraph.inventory(available: available)}"
                body.puts Default::Candidates
                candidates.sort_by { |entry| SemanticVersion.parse(entry.version) }.reverse_each do |candidate|
                    key = candidate.fullVersionName
                    if !ids.has_key?(key)
                        ids[key] = queue.size
                        queue << candidate
                    end
                    body.puts "        #{ids[key]}"
                end
            end

            private def publish(destination : String, index : IO::Memory, body : IO::Memory)
                existing = File.info?(destination, follow_symlinks: false)
                if existing
                    if !existing.file? || existing.size < Default::Header.bytesize ||
                       File.open(destination) { |file| file.read_string(Default::Header.bytesize) } != Default::Header
                        raise ArgumentError.new(Default::InvalidDestination)
                    end
                end

                temporary = File.tempfile(".graph-", ".tmp", dir: File.dirname(destination))
                begin
                    temporary.write(index.to_slice)
                    temporary.write(body.to_slice)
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
            end

        end
    end
end
