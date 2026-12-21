class ISM::Software::Configuration
    module Lifecycle
        module Default
            Warning = "Check configuration %s before using the new version"
            Retained = "Preserved configuration %s"
            RetainedDirectory = "retainedconfigurations"
            ComparisonSkipped = "Cannot compare settings with the previous configuration descriptor"
            Removed = "Previously supported setting is missing from the new descriptor: %s"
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
            unless file.path.starts_with?("/etc/")
                return false
            end
            destination = path(root, file.path)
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
    end
end
