module ISM
    class Software
        class DependencyGraph

            class Reader

                @nodes = Array(Tuple(Information?, String)).new
                @offsets = Hash(Tuple(String, String), Tuple(Int32, Int32, Int32)).new
                @verified = Hash(Int32, Bool).new
                @start = 0_i64

                def initialize(@file : File)
                end

                def close
                    @file.close
                end

                private def field(prefix : String)
                    line = @file.gets(Default::LineLimit, chomp: true)
                    if !line || !line.valid_encoding? || !line.starts_with?(prefix)
                        raise ArgumentError.new(Default::Invalid)
                    end
                    return line.byte_slice(prefix.bytesize, line.bytesize - prefix.bytesize)
                end

                # Read the small directory of offsets, leaving candidate lists on disk.
                def readIndex(root : Information, catalogue : Hash(String, Information))
                    if @file.read_string(Default::Header.bytesize) != Default::Header ||
                       field("") != DependencyGraph.checksum(path: root.filePath) || field("") != Default::Index
                        raise ArgumentError.new(Default::Invalid)
                    end

                    seen = Set(String).new
                    line = field("")
                    until line == Default::Branches
                        id = @nodes.size
                        if line != "#{Default::Node}#{id}"
                            raise ArgumentError.new(Default::Invalid)
                        end
                        port = field(Default::Port)
                        name = field(Default::Name)
                        version = field(Default::Version)
                        checksum = field(Default::Checksum)
                        if field("") != Default::Locations
                            raise ArgumentError.new(Default::Invalid)
                        end
                        key = "@#{port}:#{name}-#{version}"
                        if !seen.add?(key) || (id.zero? && key != root.fullVersionName)
                            raise ArgumentError.new(Default::Invalid)
                        end
                        software = catalogue[key]?
                        @nodes << {software, checksum}
                        entries = software ? DependencyGraph.entries(software: software) : nil
                        slot = 0
                        line = field("")
                        while line.starts_with?(Default::Option)
                            offset = field(Default::Offset).to_i
                            length = field(Default::Length).to_i
                            if offset < 0 || length <= 0 || length > Default::BranchLimit
                                raise ArgumentError.new(Default::Invalid)
                            end
                            pair = entries.try { |list| list[slot]? }
                            if pair && line == "#{Default::Option}#{Core::Data.encodeScalar(pair[0])}"
                                dependency = pair[1]
                                @offsets[{dependency.fullName, dependency.versionDescriptor}] ||= {id, offset, length}
                            end
                            slot += 1
                            line = field("")
                        end
                    end
                    if @nodes.empty?
                        raise ArgumentError.new(Default::Invalid)
                    end
                    @start = @file.pos
                end

                # Paths always come from the local catalogue, never from the index.
                private def verified(id : Int32, software : Information)
                    local, checksum = @nodes[id]
                    if !local || local.fullVersionName != software.fullVersionName
                        return false
                    end
                    return @verified[id] ||= DependencyGraph.checksum(path: software.filePath) == checksum
                end

                def candidates(key : Tuple(String, String), available : AvailableSoftware) : Array(Information)?
                    location = @offsets[key]?
                    return nil unless location
                    id, offset, length = location
                    owner = @nodes[id][0]
                    return nil unless owner && verified(id: id, software: owner)
                    return nil if @start + offset + length > @file.size
                    @file.seek(@start + offset)
                    lines = @file.read_string(length).lines
                    return nil unless lines.shift == "#{Default::Target}#{key[0]}" &&
                                      lines.shift == "#{Default::Requirement}#{Core::Data.encodeScalar(key[1])}" &&
                                      lines.shift == "#{Default::Inventory}#{DependencyGraph.inventory(available: available)}" &&
                                      lines.shift == Default::Candidates

                    # Reject omitted, added, duplicated or reordered candidates, even in a
                    # well-formed graph. Recheck once per distinct live requirement.
                    matches = DependencyGraph.matches(available: available, requirement: key[1])
                    return nil if lines.size != matches.size || lines.empty?
                    remaining = matches.to_h { |entry| {entry.fullVersionName, entry} }
                    result = Array(Information).new
                    lines.each do |line|
                        reference = line.strip.to_i
                        return nil if reference.negative?
                        candidate = @nodes[reference][0]
                        return nil unless candidate
                        entry = remaining.delete(candidate.fullVersionName)
                        return nil unless entry && verified(id: reference, software: entry)
                        if !result.empty? && SemanticVersion.parse(result.last.version) <= SemanticVersion.parse(entry.version)
                            return nil
                        end
                        result << entry
                    end
                    return result
                rescue
                    return nil
                end
            end

            # The lifetime of all cached choices is one installation plan.
            class Plan

                @remainingBytes : Int64
                @readers = Array(Reader).new
                @catalogue = Hash(String, Information).new
                @choices = Hash(Tuple(String, String), Array(Information)?).new

                def initialize(roots : Array(Information))
                    @remainingBytes = Default::Limit.to_i64
                    roots.uniq { |entry| entry.fullVersionName }.each do |root|
                        break if @readers.size >= Default::ReaderLimit
                        path = File.join(root.mainDirectoryPath, Default::Filename)
                        openIndex(root: root, path: path)
                    end
                end

                private def openIndex(root : Information, path : String)
                    info = File.info?(path, follow_symlinks: false)
                    return unless info && info.file? && info.size <= @remainingBytes
                    @remainingBytes -= info.size
                    reader = Reader.new(File.open(path))
                    if @catalogue.empty?
                        Ism.softwares.each do |available|
                            available.versions.each { |entry| @catalogue[entry.fullVersionName] = entry }
                        end
                    end
                    reader.readIndex(root: root, catalogue: @catalogue)
                    @readers << reader
                rescue
                    reader.try { |entry| entry.close }
                end

                def select(dependency : Dependency, available : AvailableSoftware) : Information
                    requirement = dependency.versionDescriptor
                    return available.greatestVersion(condition: requirement) if @readers.empty?
                    key = {dependency.fullName, requirement}
                    choices = @choices.fetch(key) do
                        found = nil
                        @readers.each do |reader|
                            found = reader.candidates(key: key, available: available)
                            break if found
                        end
                        @choices[key] = found
                    end
                    if !choices
                        return available.greatestVersion(condition: requirement)
                    end
                    if requirement != ">=0.0.0" && (requirement.includes?('>') || requirement.includes?('<'))
                        installed = choices.find { |entry| Ism.softwareIsInstalled(entry) }
                        return installed if installed
                    end
                    return choices.first
                end

                def close
                    @readers.each { |reader| reader.close }
                end
            end
        end
    end
end
