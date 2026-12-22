lib LibC
    fun openat(directory : Int, path : Char*, flags : Int, ...) : Int
end

module ISM
    class Software
        module SourceVerification
            module Default
                Hunk = /\A@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/
                Header = "+++ "
                Block = "@@"
                Context = ' '
                Addition = '+'
                Removal = '-'
                Newline = 10_u8
                Flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                Invalid = "Cannot verify corrected source for patch %s"
                Unsafe = "Cannot read a regular source file within the workspace at %s"
                Limit = 128 * 1024 * 1024
            end

            alias Regions = Hash(String, Array(Tuple(Int32, String)))

            # Resolve one component at a time against an open directory, including the final file.
            def self.read(root : String, path : String, limit : Int32 = Default::Limit) : String
                parts = path.split(PatchInformation::Default::Separator)

                if parts.any? { |part| part.empty? || part == PatchInformation::Default::Parent || part == PatchInformation::Default::Current || part.includes?('\0') }
                    raise IO::Error.new(Default::Unsafe % path)
                end

                descriptor = LibC.open(root, Default::Flags)

                if descriptor < 0
                    raise IO::Error.new(Default::Unsafe % path)
                end

                input = IO::FileDescriptor.new(descriptor)

                begin
                    parts.each do |part|
                        if !input.info.directory?
                            raise IO::Error.new(Default::Unsafe % path)
                        end

                        child = LibC.openat(input.fd, part, Default::Flags)

                        if child < 0
                            raise IO::Error.new(Default::Unsafe % path)
                        end

                        input.close
                        input = IO::FileDescriptor.new(child)
                    end

                    if !input.info.file? || input.info.size > limit
                        raise IO::Error.new(Default::Unsafe % path)
                    end

                    output = IO::Memory.new
                    size = IO.copy(input, output, limit.to_i64 + 1)

                    if size > limit
                        raise IO::Error.new(Default::Unsafe % path)
                    end

                    return output.to_s
                ensure
                    input.close
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Extract complete postimages including context. Unsupported formats fail closed.
            private def self.regions(entry : PatchInformation::Entry) : Regions
                files = Regions.new
                file = String.new
                start = 0
                remaining = 0
                buffer = String::Builder.new
                failure = Default::Invalid % entry.information.id

                entry.content.each_line(chomp: false) do |line|
                    if remaining > 0
                        if line.starts_with?(Default::Removal)
                            next
                        end

                        if !line.starts_with?(Default::Context) && !line.starts_with?(Default::Addition)
                            raise ArgumentError.new(failure)
                        end

                        buffer << line.byte_slice(1)
                        remaining -= 1

                        if remaining == 0
                            files[file] << {start, buffer.to_s}
                        end
                    elsif line.starts_with?(Default::Header)
                        header = PatchInformation::Default::DiffHeader.match(line.chomp)

                        if !header || header[1] == PatchInformation::Default::EmptySide
                            raise ArgumentError.new(failure)
                        end

                        parts = header[1].split(PatchInformation::Default::Separator)
                        strip = entry.information.stripLevel

                        if parts.size <= strip
                            raise ArgumentError.new(failure)
                        end

                        file = parts[strip..].join(PatchInformation::Default::Separator)
                        files[file] ||= Array(Tuple(Int32, String)).new
                    elsif line.starts_with?(Default::Block)
                        match = Default::Hunk.match(line)

                        if !match || file.empty?
                            raise ArgumentError.new(failure)
                        end

                        start = match[1].to_i - 1
                        remaining = match[2]?.try(&.to_i) || 1

                        if start < 0 || remaining == 0
                            raise ArgumentError.new(failure)
                        end

                        buffer = String::Builder.new
                    end
                end

                if remaining != 0 || files.empty? || files.values.any?(&.empty?)
                    raise ArgumentError.new(failure)
                end

                return files
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.matches(data : String, blocks : Array(Tuple(Int32, String))) : Bool
                last = 0
                line = 0
                offset = 0

                blocks.each do |start, expected|
                    while line < start && offset < data.bytesize
                        if data.byte_at(offset) == Default::Newline
                            line += 1
                        end

                        offset += 1
                    end

                    position = offset

                    if line != start || position < last || position + expected.bytesize > data.bytesize ||
                       data.to_slice[position, expected.bytesize] != expected.to_slice
                        found = data.byte_index(expected)

                        if !found || found < last || data.byte_index(expected, found + 1) ||
                           (found > 0 && data.byte_at(found - 1) != Default::Newline)
                            return false
                        end

                        position = found
                    end

                    last = position + expected.bytesize
                end

                return true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.verify(root : String, entries : Array(PatchInformation::Entry), records : Array(PatchInformation::Applied))
                corrections = entries.select { |entry| !entry.local && !entry.information.cves.empty? }

                if corrections.empty?
                    return
                end

                if entries.map(&.record) != records
                    raise ArgumentError.new(Default::Invalid % corrections.first.information.id)
                end

                corrections.each do |entry|
                    if entry.record.changedFiles.empty?
                        raise ArgumentError.new(Default::Invalid % entry.information.id)
                    end

                    regions(entry: entry).each do |path, blocks|
                        data = read(root: root, path: path)

                        if !matches(data: data, blocks: blocks)
                            raise ArgumentError.new(Default::Invalid % entry.information.id)
                        end
                    end
                end

                digest = Core::Security::Assessment.sequenceDigest(records: records)

                records.each do |record|
                    if !record.local && !record.cves.empty?
                        record.verifiedSequence = digest
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
