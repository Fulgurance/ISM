module ISM

    @[Core::Data::JoinedFields]
    class PatchInformation

        include Core::Data::Exportable

        module Default

            AdvisoryField = "CVES"
            AdvisoryMissing = "Unknown vulnerability"
            AdvisoryMismatch = "Software version outside affected range"
            AdvisoryRepeated = "Duplicate vulnerability identifier"
            AdvisoryDetails = "Software    %s\nPatch       %s\nAdvisory    %s"
            AdvisoryAction = "Run ism software %s showvulnerabilities"
            Fields = %w(ID REFERENCEURL AUTHOR DATE TITLE DESCRIPTION CATEGORY UPSTREAMSTATUS CHECKSUM CVES ORDER STRIPLEVEL ARCHITECTURES OPTIONS EXCLUDEDOPTIONS REQUIREDPATCHES)
            Identifier = /\A[A-Za-z0-9][A-Za-z0-9.+_-]*\z/
            DigestPattern = /\A[0-9a-fA-F]{128}\z/
            UnsafeText = /[[:cntrl:]]/
            Invalid = "Invalid patch descriptor %s"
            InvalidPath = "Expected a regular file at %s"
            InvalidPair = "Missing matching .patch or .inf file in %s"
            Mismatch = "SHA-512 mismatch for %s"
            Duplicate = "Duplicate patch ID %s"
            Missing = "Patch %s requires unavailable patch %s"
            Cycle = "Circular patch dependencies prevent applying %s"
            Unknown = "Unknown"
            Local = "local"
            Port = "port"
            Directory = "Patches"

            DiffHeader = /\A(?:---|\+\+\+) ([A-Za-z0-9_.+@\/-]+)(?:\t.*)?\z/
            UnsupportedDiff = /\A(?:\*\*\* |Index: |GIT binary patch|rename (?:from|to) |copy (?:from|to) |[0-9]+(?:,[0-9]+)?[acd][0-9])/
            OldHeader = "--- "
            NewHeader = "+++ "
            EmptySide = "/dev/null"
            Separator = '/'
            Parent = ".."
            Current = "."

            InvalidName = "Invalid patch path component %s"
            Failed = "Could not apply patch %s"
            NotFound = "Local patch not found at %s"
            Unsupported = "No source patch phase is available for %s"
            NoSourceTypes = %w(VirtualSoftware SemiVirtualSoftware KernelSoftware PythonPackageSoftware)
            PatchExtension = ".patch"
            DescriptorExtension = ".inf"

        end

        class AdvisoryError < ArgumentError
            getter title : String
            getter action : String

            def initialize(@title, @action, message : String)
                super(message)
            end
        end

        def validateLocalAdvisories(software : Software::Information, settings : CommandLine::Settings)
            if @cves.empty?
                return
            end

            assessment = Core::Security::Assessment.new(settings: settings)
            catalogue = assessment.catalogue(software: software)
            seen = Set(String).new

            @cves.each do |id|
                advisory = catalogue.find { |entry| entry.id == id }
                title = Default::AdvisoryMissing

                if advisory && advisory.affected(version: software.version)
                    if seen.add?(id)
                        next
                    end

                    title = Default::AdvisoryRepeated
                elsif advisory
                    title = Default::AdvisoryMismatch
                end

                message = Default::AdvisoryDetails % {software.fullVersionName, @id, Core::Display.safe(id)}
                raise AdvisoryError.new(title: title, action: Default::AdvisoryAction % software.fullVersionName, message: message)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        getter id = String.new
        getter referenceUrl = String.new
        getter author = String.new
        getter date = String.new
        getter title = String.new
        getter description = String.new
        getter category = String.new
        getter upstreamStatus = Default::Unknown
        getter checksum = String.new
        getter cves = Array(String).new
        getter order = 0
        getter stripLevel = 1
        getter architectures = Array(String).new
        getter options = Array(String).new
        getter excludedOptions = Array(String).new
        getter requiredPatches = Array(String).new

        # Require an existing descriptor. For example, Gcc14.inf identifies Gcc14.patch.
        def self.loadConfiguration(path : String) : PatchInformation
            return parse(content: readRegular(path: path), path: path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.parse(content : String, path : String) : PatchInformation
            document = Core::Data.parse(content: content, source: path)

            document.lines.each do |line|
                if !Default::Fields.includes?(line.text) || (line.text == Default::AdvisoryField && line.children.empty?) || line.children.any? { |child| !child.children.empty? }
                    raise ArgumentError.new(Default::Invalid % path)
                end
            end

            information = fromData(document)
            information.validate(path: path)
            return information
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def validate(path : String)
            if !Default::Identifier.matches?(@id) || @id != File.basename(path, Default::DescriptorExtension) ||
               @title.strip.empty? || Default::UnsafeText.matches?(@title) || !Default::DigestPattern.matches?(@checksum) ||
               @order < 0 || @stripLevel < 0 || !(@options & @excludedOptions).empty?
                raise ArgumentError.new(Default::Invalid % path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def writeConfiguration(path : String)
            validate(path: path)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reject symlinks and special files before reading their contents.
        def self.readRegular(path : String) : String
            flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
            descriptor = LibC.open(path, flags)

            if descriptor < 0
                raise IO::Error.new(Default::InvalidPath % path)
            end

            input = IO::FileDescriptor.new(descriptor)

            begin
                if !input.info.file?
                    raise IO::Error.new(Default::InvalidPath % path)
                end

                return input.gets_to_end
            ensure
                input.close
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Every requested option must be active. An empty architecture list matches all targets.
        def selected(software : Software::Information, architecture : String) : Bool
            return (@architectures.empty? || @architectures.includes?(architecture)) &&
                   @options.all? { |name| software.option(optionName: name) } &&
                   @excludedOptions.none? { |name| software.option(optionName: name) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Persist the applied sequence in the installed software's own Information.inf.
        @[Core::Data::JoinedFields]
        class Applied

            include Core::Data::Exportable
            def_clone

            getter id : String
            getter checksum : String
            getter local : Bool
            getter stripLevel : Int32

            getter cves : Array(String)
            getter changedFiles : Array(String)
            # Evidence belongs to the installed sequence and is excluded from patch identity.
            property verifiedSequence = String.new

            def initialize(@id = String.new, @checksum = String.new, @local = false, @stripLevel = 1,
                           @cves = Array(String).new, @changedFiles = Array(String).new)
            end

            def_equals_and_hash @id, @checksum, @local, @stripLevel, @cves, @changedFiles

        end

        # Either member of a pair can be supplied to addpatch or deletepatch.
        def self.patchPath(path : String) : String
            base = File.basename(path)
            id = base

            if base.ends_with?(Default::DescriptorExtension)
                id = base.chomp(Default::DescriptorExtension)
            elsif base.ends_with?(Default::PatchExtension)
                id = base.chomp(Default::PatchExtension)
            end

            if !Default::Identifier.matches?(id)
                raise ArgumentError.new(Default::InvalidName % path.inspect)
            end

            if base == path
                return "#{id}.patch"
            end

            return File.join(File.dirname(path), "#{id}.patch")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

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

        # Keep each local release independent, even across ports offering the same name.
        def self.localDirectory(software : Software::Information) : String
            directory = File.join(Ism.settings.rootPath, Path::PatchesDirectory.rstrip('/'))

            [software.port, software.name, software.version].each do |part|
                if part.empty? || part == "." || part == ".." || part.includes?('/') || part.includes?('\0') || File.symlink?(directory)
                    raise ArgumentError.new(Default::InvalidName % part.inspect)
                end

                directory = File.join(directory, part)
            end

            if File.symlink?(directory)
                raise ArgumentError.new(Default::InvalidName % directory)
            end

            return directory
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Only matching pairs are eligible. Never pass a descriptor to the patch executable.
        def self.files(directory : String) : Array(String)
            if File.symlink?(directory)
                raise ArgumentError.new(Default::InvalidName % directory)
            end

            if !Dir.exists?(directory)
                return Array(String).new
            end

            names = Dir.children(directory)
            patches = names.select { |name| name.ends_with?(Default::PatchExtension) }
            descriptors = names.select { |name| name.ends_with?(Default::DescriptorExtension) }

            if patches.map { |name| name.chomp(Default::PatchExtension) }.sort != descriptors.map { |name| name.chomp(Default::DescriptorExtension) }.sort
                raise ArgumentError.new(Default::InvalidPair % directory)
            end

            return patches.sort
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Recipes without a source tree cannot consume a local patch.
        def self.checkSource(software : Software::Information)
            if Default::NoSourceTypes.includes?(software.type)
                raise ArgumentError.new(Default::Unsupported % software.fullVersionName)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Only installation and import receive Entry objects with verified payloads.
        def self.entries(software : Software::Information) : Array(Entry)
            return patchFiles(software: software).map do |path, local|
                Entry.new(path: path, local: local)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Read only the port and local directories for the selected release.
        def self.patchFiles(software : Software::Information) : Array(Tuple(String, Bool))
            local = localDirectory(software: software)
            result = Array(Tuple(String, Bool)).new
            port = File.join(software.mainDirectoryPath, Default::Directory)
            [port, local].each do |directory|
                files(directory: directory).each do |name|
                    result << {File.join(directory, name), directory == local}
                end
            end

            if !result.empty?
                checkSource(software: software)
            end

            return result
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A prerequisite precedes its dependent even when it has a larger ORDER.
        def self.ordered(entries : Array(T)) : Array(T) forall T
            ids = Set(String).new

            entries.each do |entry|
                if !ids.add?(entry.information.id)
                    raise ArgumentError.new(Default::Duplicate % entry.information.id)
                end
            end

            entries.each do |entry|
                entry.information.requiredPatches.each do |required|
                    if !ids.includes?(required)
                        raise ArgumentError.new(Default::Missing % {entry.information.id, required})
                    end
                end
            end

            pending = entries.sort_by { |entry| {entry.local ? 1 : 0, entry.information.order, entry.information.id} }
            applied = Set(String).new
            result = Array(T).new

            until pending.empty?
                index = pending.index do |entry|
                    entry.information.requiredPatches.all? { |id| applied.includes?(id) }
                end

                if index.nil?
                    raise ArgumentError.new(Default::Cycle % pending.map { |entry| entry.information.id }.join(", "))
                end

                entry = pending.delete_at(index)
                applied << entry.information.id
                result << entry
            end

            return result
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Check both the complete graph and the subset selected for this build.
        def self.plan(software : Software::Information) : Array(Entry)
            all = entries(software: software)

            if all.empty?
                return all
            end

            ordered(entries: all)
            return selectEntries(all: all, software: software)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.selectEntries(all : Array(T), software : Software::Information) : Array(T) forall T
            if all.empty?
                return all
            end

            architecture = Ism.settings.systemTargetArchitecture

            selected = all.select do |entry|
                entry.information.selected(software: software, architecture: architecture)
            end

            return ordered(entries: selected)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
