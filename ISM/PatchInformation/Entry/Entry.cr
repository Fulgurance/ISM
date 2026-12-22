module ISM
    class PatchInformation
        class Entry

            getter information : PatchInformation
            getter local : Bool
            getter content : String
            getter descriptor : String

            # Keep the verified bytes so a subsequent file change cannot alter the patch input.
            def initialize(path : String, @local : Bool)
                descriptorPath = "#{path.chomp(Default::PatchExtension)}#{Default::DescriptorExtension}"
                @descriptor = ISM::Error.guard { PatchInformation.readRegular(path: descriptorPath) }

                @information = ISM::Error.guard { PatchInformation.parse(content: @descriptor, path: descriptorPath) }

                @content = ISM::Error.guard { PatchInformation.readRegular(path: path) }

                ISM::Error.guard do
                    if Digest::SHA512.hexdigest(@content) != @information.checksum.downcase
                        raise ArgumentError.new(Default::Mismatch % path)
                    end
                end
            end

            # Both sides of a unified diff count. An empty list means unknown scope.
            private def changedFiles : Array(String)
                files = Set(String).new
                awaitingNew = false

                @content.each_line do |line|
                    if Default::UnsupportedDiff.matches?(line)
                        return Array(String).new
                    end

                    if !line.starts_with?(Default::OldHeader) && !line.starts_with?(Default::NewHeader)
                        next
                    end

                    header = Default::DiffHeader.match(line)

                    if !header || awaitingNew != line.starts_with?(Default::NewHeader)
                        return Array(String).new
                    end

                    awaitingNew = !awaitingNew
                    path = header[1]

                    if path == Default::EmptySide
                        next
                    end

                    parts = path.split(Default::Separator)

                    if parts.size <= @information.stripLevel || parts.any? { |part| part.empty? || part == Default::Parent || part == Default::Current }
                        return Array(String).new
                    end

                    files << parts[@information.stripLevel..].join(Default::Separator)
                end

                if awaitingNew
                    return Array(String).new
                end

                return files.to_a.sort
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Ordered records identify the source, ID, effective strip level and exact payload.
            def record : Applied
                return Applied.new(id: @information.id, checksum: @information.checksum.downcase,
                                   local: @local, stripLevel: @information.stripLevel,
                                   cves: @information.cves.dup, changedFiles: changedFiles)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
