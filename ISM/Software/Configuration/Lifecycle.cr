class ISM::Software::Configuration
    module Lifecycle
        module Default
            Temporary = ".ism-merge-"
            Copy = "/usr/bin/cp"
            Attributes = %w(--attributes-only --preserve=all --)
            Files = "CONFIGURATIONFILES"
            Prefix = "    path: "
            ConfigRoot = "/etc/"
            External = "External"
            Warning = "Check configuration %s before using the new version"
            Retained = "Preserved configuration %s"
            RetainedDirectory = "retainedconfigurations"
            ComparisonSkipped = "Cannot compare settings with the previous configuration descriptor"
            Removed = "Previously supported setting is missing from the new descriptor: %s"
        end

        def self.pinned?(software, path)
            seen = Set(Tuple(String, String)).new

            software.configurationHistory.reverse_each do |edit|
                if edit.file == path && seen.add?({edit.section, edit.keyword}) && !edit.automatic
                    return true
                end
            end
            false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.declared(software)
            paths = Set(String).new

            software.resources.fetch(Default::Files, [] of String).each do |line|
                logical = line.lchop(Default::Prefix)

                unless line.starts_with?(Default::Prefix) && logical.starts_with?(File::SEPARATOR) &&
                       logical.lchop('/').split('/').all? { |part| Configuration::Default::PathPart.matches?(part) && part != "." && part != ".." } &&
                       paths.add?(logical)
                    raise ArgumentError.new(Configuration::Default::Unsafe)
                end
            end
            paths
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Capture only unambiguous, non-secret defaults from the distribution.
        def self.defaults(software, staged)
            files = load(software: software).try(&.files) || [] of ConfigFile
            software.configurationDefaults.clear

            files.each do |file|
                candidate = path(root: staged, logical: file.path)

                if !File.file?(candidate) || file.grammar.scoped? || file.entries.any? { |item| item.secret? || item.multiple }
                    next
                end

                begin
                    parser = Parser.open(file: file, text: safeRead(path: candidate))
                    parser.validate
                    rows = file.entries.map do |entry|
                        occurrences = parser.occurrences(entry: entry)

                        if occurrences.size > 1
                            raise ArgumentError.new(Configuration::Default::Unsafe)
                        end

                        row = Information::ConfigurationDefault.new
                        row.file = file.path
                        row.keyword = entry.keyword
                        row.section = entry.section
                        row.value = occurrences.first?.try(&.value)
                        row
                    end
                    software.configurationDefaults.concat(rows)
                rescue error : ArgumentError
                    ISM::Core::Notification.runningSubProcess(Default::Warning % file.path)
                end
            end
            files
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.merge(file, live, previous, incoming)
            original = Parser.open(file: file, text: live)
            original.validate
            result = original
            detected = [] of Information::ConfigurationEdit
            old = previous.configurationDefaults.select { |item| item.file == file.path }
            fresh = incoming.configurationDefaults.select { |item| item.file == file.path }

            if old.empty? || fresh.size != file.entries.size
                return live
            end

            file.entries.each do |entry|
                match = old.find { |item| item.keyword == entry.keyword && item.section == entry.section }
                nextValue = fresh.find { |item| item.keyword == entry.keyword && item.section == entry.section }
                choice = previous.configurationHistory.reverse_each.find do |edit|
                    edit.file == file.path && edit.keyword == entry.keyword && edit.section == entry.section
                end
                values = original.occurrences(entry: entry)

                if !nextValue || (choice && !choice.automatic) || values.size > 1
                    next
                end

                current = values.first?.try(&.value)

                if (match && current != match.value) || (!match && current)
                    edit = Information::ConfigurationEdit.new
                    edit.time = Time.utc.to_rfc3339
                    edit.transaction = Random::Secure.hex
                    edit.file = file.path
                    edit.section = entry.section
                    edit.keyword = entry.keyword
                    edit.requester = Default::External
                    edit.previous = [match.try(&.value)].compact.inspect
                    edit.current = [current].compact.inspect
                    edit.afterDigest = Digest::SHA512.hexdigest(live)
                    detected << edit
                    next
                end

                if current == match.try(&.value) && current != nextValue.value
                    result = result.change(entry: entry, value: nextValue.value)
                end
            end
            result.validate
            incoming.configurationHistory.concat(detected)
            result.text
        rescue error : ArgumentError
            ISM::Core::Notification.runningSubProcess(Default::Warning % file.path)
            live
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.descriptor(software)
            File.join(File.dirname(software.installedFilePath), Configuration::Default::Filename)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.safeRead(path : String) : String
            flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
            fd = LibC.open(path, flags)

            if fd < 0
                raise IO::Error.new(Configuration::Default::Unsafe)
            end
            io = IO::FileDescriptor.new(fd)

            begin
                unless io.info.file? && io.info.size <= Configuration::Default::MaximumBytes
                    raise IO::Error.new(Configuration::Default::Unsafe)
                end
                bytes = IO::Memory.new
                IO.copy(io, bytes, Configuration::Default::MaximumBytes + 1)
                if bytes.size > Configuration::Default::MaximumBytes
                    raise IO::Error.new(Configuration::Default::Unsafe)
                end
                bytes.to_s
            ensure
                io.close
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.path(root : String, logical : String)
            unless Configuration.safePath?(logical)
                raise ArgumentError.new(Configuration::Default::Unsafe)
            end
            current = root

            logical.lchop('/').split('/').each do |part|
                current = File.join(current, part)

                if File.symlink?(current)
                    raise IO::Error.new(Configuration::Default::Unsafe)
                end
            end
            current
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.load(software)
            path = File.join(software.mainDirectoryPath, Configuration::Default::Filename)

            unless File.exists?(path)
                return
            end
            Configuration.fromData(safeRead(path), path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Check the exact bytes that will survive the installation, including local edits.
        def self.inspectUpgrade(software, replaced, staged, previous)
            incoming = load(software)
            old = descriptor(replaced || software)

            if File.file?(old)
                # The old descriptor only supplies the removed-key comparison.
                # Never use it to interpret files under the incoming rules.
                previousData = safeRead(old)
                previousConfig = begin
                    Configuration.fromData(previousData, old)
                rescue error : ArgumentError
                    unless incoming
                        raise error
                    end
                    ISM::Core::Notification.runningSubProcess(Default::ComparisonSkipped)
                    nil
                end
                (previousConfig.try(&.files) || Array(ConfigFile).new).each do |file|
                    nextFile = incoming.try(&.files.find { |f| f.path == file.path })

                    file.entries.each do |entry|
                        unless nextFile.try(&.entries.any? { |e| e.section == entry.section && e.keyword == entry.keyword })
                            ISM::Core::Notification.runningSubProcess(Default::Removed % entry.keyword)
                        end
                    end
                end
            end
            unless incoming
                return
            end
            root = File.realpath(Ism.settings.rootPath)
            guard = ISM::Software::SecurityMetadata::MountGuard.new(root)

            incoming.files.each do |file|
                candidate = path(staged, file.path)

                if File.file?(candidate)
                    begin
                        Parser.open(file, safeRead(candidate)).validate
                    rescue error : ArgumentError
                        unless error.message == Configuration::Default::Unsupported
                            raise error
                        end
                        ISM::Core::Notification.runningSubProcess(Default::Warning % file.path)
                    end
                end
                unless previous.has_key?(file.path)
                    next
                end
                begin
                    live = path(root, file.path)
                    guard.checkDestination(live)
                    if File.file?(live)
                        Parser.open(file, safeRead(live)).validate
                    end
                rescue
                    ISM::Core::Notification.runningSubProcess(Default::Warning % file.path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.pin(software)
            source = File.join(software.mainDirectoryPath, Configuration::Default::Filename)
            folder = File.dirname(software.installedFilePath)
            map = File.join(folder, Configuration::Default::Map)

            if File.file?(source)
                data = safeRead(source)
                Configuration.fromData(data, source)
                rules = safeRead(software.securityMapFilePath)
                ISM::Software::SecurityMap.fromData(rules, software.securityMapFilePath)
                publish(map, rules)
                publish(descriptor(software), data)
            else
                File.delete?(descriptor(software))
                File.delete?(map)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.publish(path, text)
            tmp = File.tempfile(".configuration-", nil, dir: File.dirname(path))

            begin
                tmp.print(text)
                tmp.flush
                tmp.fsync
                tmp.close
                File.rename(tmp.path, path)
            ensure
                tmp.close
                File.delete?(tmp.path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.retain?(file, root, guard)
            unless file.path.starts_with?(Default::ConfigRoot) || file.distributedChecksum
                return false
            end
            unless file.path.starts_with?(File::SEPARATOR) && file.path.split('/').none? { |part| part == "." || part == ".." }
                return true
            end

            destination = File.join(root, file.path)

            if File.realpath(File.dirname(destination)) != File.dirname(destination)
                return true
            end
            guard.checkDestination(destination)
            unless File.exists?(destination) && file.checksum
                return false
            end
            if file.adoptedConfiguration
                return true
            end
            current = ISM::Software::Information::InstalledFile.capture(file.path, destination)

            if file.generatedConfiguration
                return current.try(&.checksum) != file.checksum
            end
            current.try(&.checksum) != (file.distributedChecksum || file.checksum)
        rescue
            true
        end

        def self.remember(software, paths)
            if paths.empty?
                return
            end
            folder = File.join(Ism.settings.rootPath, ISM::Path::RuntimeDataDirectory, Default::RetainedDirectory)
            Dir.mkdir_p(folder, 0o700)
            destination = File.join(folder, "#{Digest::SHA256.hexdigest(software.fullVersionName)}.inf")

            data = String.build do |buffer|
                buffer.puts "SOFTWARE", "    #{software.fullVersionName}", "FILES"
                paths.each do |entry|
                    buffer.puts "    #{ISM::Core::Data.encodeScalar(entry)}"
                    ISM::Core::Notification.runningSubProcess(Default::Retained % entry.inspect)
                end
            end
            publish(destination, data)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.publishMerge(destination, original, merged)
            parent = File.dirname(destination)

            unless File.realpath(parent) == parent && !File.symlink?(destination)
                raise IO::Error.new(Configuration::Default::Unsafe)
            end

            File.tempfile(Default::Temporary, dir: parent) do |tmp|
                tmp.print(merged)
                tmp.flush
                tmp.fsync
                tmp.close
                status = Ism.runSystemCommand(executable: Default::Copy, arguments: Default::Attributes + [destination, tmp.path],
                                              path: File::SEPARATOR_STRING, input: IO::Memory.new, quiet: true)

                unless status.success? && safeRead(path: tmp.path) == merged && safeRead(path: destination) == original
                    raise IO::Error.new(Configuration::Default::Changed)
                end
                File.rename(tmp.path, destination)
            ensure
                tmp.close
                File.delete?(tmp.path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
