module ISM

    # Only the exported UAPI belongs to the active provider. Kernel build files
    # and other packages sharing an include directory never enter this set.
    class KernelHeaders
        alias Package = Software::Information
        alias Record = Software::Information::InstalledFile
        module Default
            UsrDirectory = "/usr"
            IncludeDirectory = "#{UsrDirectory}/include"
            SourcesDirectory = "#{UsrDirectory}/src"
            VersionHeader = "#{IncludeDirectory}/linux/version.h"
            TypesHeader = "#{IncludeDirectory}/linux/types.h"
            Makefile = "Makefile"
            TemporaryDirectoryPrefix = "headers-"
        end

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

module ISM
    class CommandLine
        private def kernelSources
            @installedSoftwares.select { |software| software.kernelSourcesCandidate && software.isKernelSources }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # An unavailable installer must never make a recorded owner disappear.
        private def headerOwner
            owners = @installedSoftwares.select(&.ownsKernelHeaders)

            owners.each do |owner|
                unless owner.kernelSourcesCandidate && owner.isKernelSources
                    raise IO::Error.new("Cannot verify the Linux API header provider #{owner.fullVersionName}. Check #{owner.requireFilePath}.")
                end
            end
            if owners.size > 1
                raise IO::Error.new("Multiple Linux API header providers recorded")
            end
            owners.first?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def latestSources(name : String, excluding = Set(String).new)
            kernelSources.select do |item|
                (name.empty? || item.fullName.compare(name, case_insensitive: true) == 0) &&
                    item.architectures.includes?(@settings.systemTargetArchitecture) && !blocked?(item) &&
                    !excluding.includes?(item.fullVersionName) && !@pendingSoftwareInstallations.includes?(item.fullVersionName)
            end.max_by? { |item| SemanticVersion.parse(item.version) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def headerCandidate(incoming : Software::Information)
            excluded = Set{incoming.fullVersionName}
            replacedVersion(incoming).try { |item| excluded << item.fullVersionName }
            latest = latestSources("", excluded)

            if latest && SemanticVersion.parse(latest.version) > SemanticVersion.parse(incoming.version)
                return latest
            end
            incoming
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def exportsKernelHeaders(incoming : Software::Information) : Bool
            headerCandidate(incoming).try(&.fullVersionName) == incoming.fullVersionName
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def regenerateHeaders(provider : Software::Information)
            verifyAllowed(provider)
            if @settings.targetSecuritySettings.securityPolicy != Core::Security::Assessment::Default::Disabled
                review = Core::Security::Assessment.new(@settings)

                if review.exposed(provider, installed: true)
                    approveAddition(provider, review)
                end
            end
            relative = KernelHeaders.sourceDirectory(provider)
            directory = File.join(File.realpath(@settings.rootPath), relative)
            makefile = File.join(directory, KernelHeaders::Default::Makefile)
            record = provider.installedFiles.find { |file| file.path == "#{relative}/#{KernelHeaders::Default::Makefile}" }

            unless record && record.checksum && File.realpath(directory) == directory &&
                   Software::Information::InstalledFile.capture(record.path, makefile).try(&.checksum) == record.checksum
                raise IO::Error.new("Cannot verify installed kernel Makefile at #{makefile}")
            end
            source = targetSystemInformation.handleChroot ? relative : directory

            KernelHeaders.generate(self, source) do |output|
                KernelHeaders.new(provider, headerOwner, output, @installedSoftwares)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareHeaderTransfer(incoming : Software::Information, stagedRoot : String)
            provider = headerCandidate(incoming)

            unless provider
                return
            end
            if provider.fullVersionName == incoming.fullVersionName
                transfer = KernelHeaders.new(provider, headerOwner, File.join(stagedRoot, KernelHeaders::Default::IncludeDirectory), @installedSoftwares)
            else
                if provider.fullVersionName == headerOwner.try(&.fullVersionName)
                    return
                end
                transfer = regenerateHeaders(provider)
            end
            root = File.realpath(@settings.rootPath)
            transfer.check(root, Software::SecurityMetadata::MountGuard.new(root))
            transfer
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def publishKernelHeaders(transfer : KernelHeaders)
            root = File.realpath(@settings.rootPath)
            privileged = targetSystemInformation.handleChroot || root == "/"

            if privileged
                metadata = Software::SecurityMetadata.new(self)
            end
            guard = metadata.try(&.mountGuard) || Software::SecurityMetadata::MountGuard.new(root)
            provider = @installedSoftwares.find! { |item| item.fullVersionName == transfer.provider.fullVersionName }
            previous = transfer.previous

            if privileged
                map = provider.securityMap
            end
            updateInstalledRecords do
                transfer.publish(root, guard, metadata, map) do |records|
                    original = provider.installedFiles
                    remaining = original.reject { |file| KernelHeaders.exported?(file.path) }
                    replaceInstalledFileList(provider, remaining + records)
                    if previous && previous.fullVersionName != provider.fullVersionName
                        begin
                            replaceInstalledFileList(previous, previous.installedFiles.reject { |file| KernelHeaders.exported?(file.path) })
                        rescue exception
                            replaceInstalledFileList(provider, original)
                            raise exception
                        end
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # An explicit component selection can change flavour even if its sources
        # are already installed. A parallel source installation cannot do this.
        def selectKernelSources(name : String)
            provider = latestSources(name) || raise IO::Error.new("No installed kernel sources for #{name}")
            KernelSettings.save(provider)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def refreshKernelSelection(previous : Software::Information, incoming : Software::Information)
            if selectedKernel(identityOnly: true).fullVersionName == previous.fullVersionName
                KernelSettings.save(incoming)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def prepareKernelRemoval(packages : Array(Software::Information))
            removed = packages.map(&.fullVersionName).to_set

            unless @installedSoftwares.any? do |item|
                removed.includes?(item.fullVersionName) && (item.ownsKernelHeaders || (item.kernelSourcesCandidate && item.isKernelSources))
            end
                return
            end
            selected = selectedKernel(identityOnly: true)

            if owner = headerOwner
                if removed.includes?(owner.fullVersionName)
                    fallback = latestSources("", removed)

                    unless fallback
                        raise IO::Error.new("Select another kernel source provider before removing #{owner.fullVersionName}.")
                    end
                    publishKernelHeaders(regenerateHeaders(fallback))
                    packages.each do |item|
                        if item.fullVersionName == owner.fullVersionName
                            item.installedFiles = owner.installedFiles
                        end
                    end
                end
            end
            if removed.includes?(selected.fullVersionName)
                replacement = latestSources(selected.fullName, removed) || raise IO::Error.new("No replacement kernel selected.")
                KernelSettings.save(replacement)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
