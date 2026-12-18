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
        end

        def self.safeRead(path : String) : String
            flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
            fd = LibC.open(path, flags)
            raise IO::Error.new(Configuration::Default::Unsafe) if fd < 0
            io = IO::FileDescriptor.new(fd)
            begin
                raise IO::Error.new(Configuration::Default::Unsafe) unless io.info.file? && io.info.size <= Configuration::Default::MaximumBytes
                bytes = IO::Memory.new
                IO.copy(io, bytes, Configuration::Default::MaximumBytes + 1)
                raise IO::Error.new(Configuration::Default::Unsafe) if bytes.size > Configuration::Default::MaximumBytes
                bytes.to_s
            ensure
                io.close
            end
        end

        def self.path(root : String, logical : String)
            raise ArgumentError.new(Configuration::Default::Unsafe) unless Configuration.safePath?(logical)
            current = root
            logical.lchop('/').split('/').each do |part|
                current = File.join(current, part)
                raise IO::Error.new(Configuration::Default::Unsafe) if File.symlink?(current)
            end
            current
        end

        def self.load(software)
            path = File.join(software.mainDirectoryPath, Configuration::Default::Filename)
            return unless File.exists?(path)
            Configuration.fromData(safeRead(path), path)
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
                    raise error unless incoming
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
            return unless incoming
            root = File.realpath(Ism.settings.rootPath)
            guard = ISM::Software::SecurityMetadata::MountGuard.new(root)
            incoming.files.each do |file|
                candidate = path(staged, file.path)
                if File.file?(candidate)
                    begin
                        Parser.open(file, safeRead(candidate)).validate
                    rescue error : ArgumentError
                        raise error unless error.message == Configuration::Default::Unsupported
                        ISM::Core::Notification.runningSubProcess(Default::Warning % file.path)
                    end
                end
                next unless previous.has_key?(file.path)
                begin
                    live = path(root, file.path)
                    guard.checkDestination(live)
                    Parser.open(file, safeRead(live)).validate if File.file?(live)
                rescue
                    ISM::Core::Notification.runningSubProcess(Default::Warning % file.path)
                end
            end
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
        end

        def self.retain?(file, root, guard)
            return false unless file.path.starts_with?("/etc/")
            destination = path(root, file.path)
            guard.checkDestination(destination)
            return false unless File.exists?(destination) && file.checksum
            return true if file.adoptedConfiguration
            current = ISM::Software::Information::InstalledFile.capture(file.path, destination)
            return current.try(&.checksum) != file.checksum if file.generatedConfiguration
            current.try(&.checksum) != (file.distributedChecksum || file.checksum)
        rescue
            true
        end

        def self.remember(software, paths)
            return if paths.empty?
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
        end
    end
end
