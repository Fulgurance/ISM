module ISM
    # Only the exported UAPI belongs to the active provider. Kernel build files
    # and other packages sharing an include directory never enter this set.
    class KernelHeaders
        alias Package = Software::Information
        alias Record = Software::Information::InstalledFile

        def self.sourceDirectory(package : Package)
            File.join(Default::SourcesDirectory, package.versionName.downcase)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        getter provider : Package
        getter previous : Package?
        @headers = Hash(String, String).new
        @ownedDirectories = Set(String).new
        @old = Hash(String, Record).new
        @directories = Set(String).new

        def self.exported?(path : String) : Bool
            path == Default::IncludeDirectory || path.starts_with?("#{Default::IncludeDirectory}/")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.generate(command : CommandLine, sources : String, &)
            base = command.settings.temporaryPath
            Dir.mkdir_p(base)
            name = "#{Default::TemporaryDirectoryPrefix}#{Random::Secure.hex(16)}"
            scratch = File.join(base, name)
            Dir.mkdir(scratch, 0o700)
            begin
                chroot = command.targetSystemInformation.handleChroot
                output = chroot ? "/#{Path::TemporaryDirectory}#{name}" : scratch

                options = chroot ? command.settings.chrootMakeOptions : command.settings.makeOptions

                jobs = options.split.select { |option| /\A-j[1-9][0-9]*\z/.matches?(option) }.join(" ")
                arch = KernelOptionCatalog.makeArchitecture(command.kernelConfigurationArchitecture)
                arguments = "#{jobs} -C #{Process.quote(sources)} ARCH=#{Process.quote(arch)} O=#{Process.quote(output)} headers"
                result = command.runSystemCommand(command: "make #{arguments}", installerOutput: true)

                unless result.success?
                    raise IO::Error.new("Failed to export Linux headers from #{sources}")
                end
                yield File.join(scratch, Default::IncludeDirectory)
            ensure
                FileUtils.rm_r(scratch)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # make headers also produces build bookkeeping. Export only regular headers.
        def self.eachHeader(directory : String, prefix = "", &block : String, String ->)
            unless File.info(directory, follow_symlinks: false).directory?
                raise IO::Error.new("Invalid header directory #{directory}")
            end
            Dir.each_child(directory) do |name|
                path = File.join(directory, name)
                relative = "#{prefix}/#{name}"
                info = File.info(path, follow_symlinks: false)

                if info.directory?
                    eachHeader(path, relative, &block)
                elsif name.ends_with?(".h")
                    unless info.file?
                        raise IO::Error.new("Invalid header #{path}")
                    end
                    block.call(relative, path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.stage(output : String, destination : String)
            eachHeader(output) do |relative, source|
                path = "#{destination}#{relative}"
                Dir.mkdir_p(File.dirname(path))
                File.copy(source, path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def initialize(@provider : Package, @previous : Package?, includePath : String, installed : Array(Package))

            ISM::Error.guard do
                KernelHeaders.eachHeader(includePath) do |relative, source|
                    @headers["#{Default::IncludeDirectory}#{relative}"] = File.read(source)
                end
                unless @headers.has_key?(Default::VersionHeader) && @headers.has_key?(Default::TypesHeader)
                    raise IO::Error.new("Incomplete Linux API headers for #{@provider.fullVersionName}")
                end

                previous.try do |package|
                    package.installedFiles.each do |file|
                        unless KernelHeaders.exported?(file.path)
                            next
                        end
                        unless file.checksum
                            @ownedDirectories << file.path
                            next
                        end
                        unless file.path.ends_with?(".h") && File.expand_path(file.path) == file.path
                            raise IO::Error.new("Unexpected exported path #{file.path}")
                        end

                        @old[file.path] = file
                    end
                end
                installed.each do |package|
                    if package.fullVersionName == previous.try(&.fullVersionName)
                        next
                    end
                    package.installedFiles.each do |file|
                        if @headers.has_key?(file.path) || @old.has_key?(file.path)
                            raise IO::Error.new("#{file.path} belongs to #{package.fullVersionName}")
                        end
                    end
                end
                (@old.keys | @headers.keys).each do |path|
                    parent = File.dirname(path)

                    while KernelHeaders.exported?(parent)
                        @directories << parent
                        parent = File.dirname(parent)
                    end
                end
            end
        end

        def check(root : String, guard : Software::SecurityMetadata::MountGuard)
            ([Default::UsrDirectory] + @directories.to_a.sort).each do |path|
                destination = File.join(root, path)
                guard.checkDestination(destination)
                if info = File.info?(destination, follow_symlinks: false)
                    unless info.directory?
                        raise IO::Error.new("A physical directory is required at #{path}")
                    end
                end
            end
            (@old.keys | @headers.keys).each do |path|
                destination = File.join(root, path)
                guard.checkDestination(destination)
                if info = File.info?(destination, follow_symlinks: false)
                    record = @old[path]?

                    unless record && info.file?
                        raise IO::Error.new("Unmanaged header at #{path}")
                    end
                    if Record.capture(path, destination).try(&.checksum) != record.checksum
                        raise IO::Error.new("Locally modified Linux header at #{path}")
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep the existing inodes until the files and both records have been written.
        def publish(root : String, guard : Software::SecurityMetadata::MountGuard,
                    metadata : Software::SecurityMetadata?, map : Software::SecurityMap?, &)
            check(root, guard)
            created = Array(String).new
            backups = Hash(String, String?).new
            records = Array(Record).new

            begin
                Core::Security.runAsSuperUser(validCondition: !metadata.nil?, propagate: true) do
                    @directories.to_a.sort.each do |path|
                        destination = File.join(root, path)

                        unless Dir.exists?(destination)
                            Dir.mkdir(destination, 0o755)
                            created << destination
                            if metadata && map
                                metadata.apply(destination, map.descriptor(path, destination))
                            end
                        end
                        if created.includes?(destination) || @ownedDirectories.includes?(path)
                            records << Record.new(path)
                        end
                    end

                    (@headers.keys + (@old.keys - @headers.keys)).each do |path|
                        destination = File.join(root, path)
                        directory = File.dirname(destination)
                        backup = nil

                        if File.exists?(destination)
                            backup = File.tempname(".ism-header-", dir: directory)
                            File.link(destination, backup)
                        end

                        backups[destination] = backup

                        if content = @headers[path]?
                            descriptor = nil
                            temporary = File.tempfile(".ism-export-", dir: directory)

                            begin
                                temporary.print(content)
                                temporary.close
                                if metadata && map
                                    descriptor = map.descriptor(path, temporary.path)
                                    metadata.apply(temporary.path, descriptor, label: false)
                                else
                                    File.chmod(temporary.path, 0o644)
                                end
                                File.rename(temporary.path, destination)
                                if metadata && descriptor
                                    metadata.applyLabel(destination, descriptor.selinux.label)
                                end
                            ensure
                                temporary.close
                                File.delete?(temporary.path)
                            end

                            record = Record.capture(path, destination) || raise IO::Error.new("Missing header #{path}")
                            records << record
                        else
                            File.delete?(destination)
                        end
                    end
                end
                records.each { |file| file.installationPass = CommandLine::Default::FinalInstallationPass }
                yield records
            rescue exception
                Core::Security.runAsSuperUser(validCondition: !metadata.nil?, propagate: true) do
                    backups.each do |destination, backup|
                        if backup
                            File.rename(backup, destination)
                            File.delete?(backup)
                        else
                            File.delete?(destination)
                        end
                    end
                    created.reverse_each { |directory| 
                        if Dir.empty?(directory)
                            Dir.delete(directory)
                        end
                     }
                end
                raise exception
            end
            Core::Security.runAsSuperUser(validCondition: !metadata.nil?, propagate: true) do
                backups.each_value { |backup| 
                    if backup
                        File.delete?(backup)
                    end
                 }
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
