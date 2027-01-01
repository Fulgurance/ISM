module ISM::CommandLine::Context

    private def validateKernelBytes(record, configuration)
        unless Digest::SHA512.hexdigest(configuration) == record.configuration &&
               usableKernelConfiguration?(configuration: configuration, installed: true)
            raise IO::Error.new(Integrity::Default::KernelFailure % record.release)
        end

        configuration
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def authenticatedConfiguration(record)
        path = File.join(@hostSettings.targetPath, "boot", "config-#{record.release}")

        if File.info?(path, follow_symlinks: false)
            data = Integrity.kernelFile(path: path, limit: Core::KernelReader::Default::Limit) do |file|
                output = IO::Memory.new

                IO.copy(file, output, Core::KernelReader::Default::Limit + 1)
                output.to_s
            end

            validateKernelBytes(record: record, configuration: data)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def installedKernelBaseline
        image = File.join(@hostSettings.targetPath, "boot", "vmlinuz-#{publishedRelease}")

        if kernelInstallationPresent?(image: image)
            recoverKernelConfiguration(image: image, imageAvailable: File.file?(image))
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def verifyKernelInstallation(release, owner)
        record = Integrity.kernelRecord(release: release, owner: owner)
        boot = File.join(@hostSettings.targetPath, "boot")
        image = File.join(boot, "vmlinuz-#{release}")
        map = File.join(boot, "System.map-#{release}")
        modules = File.join(@hostSettings.targetPath, "lib/modules", release)
        config = File.join(boot, "config-#{release}")

        if (File.info?(image, follow_symlinks: false) && Integrity.kernelDigest(path: image) != record.image) ||
           (File.info?(config, follow_symlinks: false) && Integrity.kernelDigest(path: config) != record.configuration) ||
           Integrity.kernelDigest(path: map) != record.systemMap || Integrity.kernelModules(path: modules) != record.modules
            raise IO::Error.new(Integrity::Default::KernelFailure % release)
        end

        record
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Refuse stale or redirected paths before the first write to an existing module tree.
    private def checkModuleDestination(staged, installed)
        if entry = File.info?(staged, follow_symlinks: false)
            unless entry.directory?
                raise IO::Error.new(Integrity::Default::Unsafe % staged)
            end
        end

        if File.info?(installed, follow_symlinks: false)
            unless File.info(installed, follow_symlinks: false).directory? && Dir.exists?(staged)
                raise IO::Error.new(Integrity::Default::Changed % installed)
            end

            Dir.each_child(installed) do |name|
                source = File.join(staged, name)
                target = File.join(installed, name)
                info = File.info?(source, follow_symlinks: false)

                if info && info.directory?
                    checkModuleDestination(staged: source, installed: target)
                elsif !info || !info.file? || !File.info(target, follow_symlinks: false).file?
                    raise IO::Error.new(Integrity::Default::Changed % target)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Never sign stale modules left over from an earlier build of the same release.
    private def verifyPublishedModules(staged, installed)
        if !File.info?(staged, follow_symlinks: false) && !File.info?(installed, follow_symlinks: false)
            return
        end

        expected = Dir.children(staged).sort.reject do |name|
            name.in?("source", "build") && File.symlink?(File.join(staged, name))
        end

        unless expected == Dir.children(installed).sort
            raise IO::Error.new(Integrity::Default::Changed % installed)
        end

        expected.each do |name|
            source = File.join(staged, name)
            target = File.join(installed, name)
            info = File.info(source, follow_symlinks: false)

            if info.directory? && File.info(target, follow_symlinks: false).directory?
                verifyPublishedModules(staged: source, installed: target)
            elsif !info.file? || Integrity.kernelDigest(path: source, minimum: 0) != Integrity.kernelDigest(path: target, minimum: 0)
                raise IO::Error.new(Integrity::Default::Changed % target)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # A selected source tree alone does not mean this release was installed.
    # For example, System.map can survive deletion of both boot files.
    private def kernelInstallationPresent?(image : String) : Bool
        systemMap = File.join(@hostSettings.targetPath, "boot", "System.map-#{publishedRelease}")
        modules = File.join(@hostSettings.targetPath, "lib", "modules", publishedRelease)

        return [image, installedKernelConfigPath, systemMap, modules, releaseRecord].any? do |path|
            !File.info?(path, follow_symlinks: false).nil?
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Reject malformed assignments, duplicate symbols and comment-only files.
    # A source configuration from an older release may still seed olddefconfig.
    private def usableKernelConfiguration?(configuration : String, installed : Bool) : Bool
        if !configuration.valid_encoding? || configuration.includes?('\0')
            return false
        end

        symbols = Set(String).new
        assigned = false

        configuration.each_line do |line|
            if line.empty?
                next
            end

            setting = CommandLine::Default::KernelSettingLine.match(line)

            if setting
                assigned = true
            elsif line.starts_with?("# CONFIG_")
                if CommandLine::Default::KernelSettingLine.matches?(line.lchop("# "))
                    next
                end

                setting = CommandLine::Default::KernelDisabledLine.match(line)
            elsif line.starts_with?("#")
                header = CommandLine::Default::KernelReleaseLine.match(line)

                if installed && header && header[1] != publishedRelease && header[1] != mainKernelVersion
                    return false
                end
                next
            end

            if !setting || !symbols.add?(setting[1])
                return false
            end
        end

        return assigned
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Never use the host kernel as evidence about a separate installation.
    private def runningKernelMatches? : Bool
        if @hostSettings.targetPath != "/" || !File.file?(Core::KernelReader::Default::Running)
            return false
        end

        return File.read("/proc/sys/kernel/osrelease").strip == publishedRelease
    rescue exception : IO::Error
        return false
    end

    # Only installed or matching running configurations can avoid a rebuild.
    private def recoverKernelConfiguration(image : String, imageAvailable : Bool) : String?
        release = publishedRelease
        record = verifyKernelInstallation(release: release, owner: selectedKernel(identityOnly: true).fullVersionName)
        saved = authenticatedConfiguration(record: record)

        if saved
            return saved
        end

        Core::Notification.kernelResolutionMessage(message: CommandLine::Default::KernelConfigurationUnavailable % {mainKernelVersion, installedKernelConfigPath})
        Core::Notification.runningSubProcess(message: CommandLine::Default::KernelRecoverySearch)

        if imageAvailable
            embedded = Integrity.kernelFile(path: image) do |input|
                unless Digest::SHA512.new.update(input).hexfinal == record.image
                    raise IO::Error.new(Integrity::Default::KernelFailure % release)
                end

                input.rewind
                Core::KernelReader.extract(input: input)
            end

            if embedded
                validateKernelBytes(record: record, configuration: embedded)
                Core::Notification.runningSubProcess(message: CommandLine::Default::KernelRecoveredImage % image)
                return embedded
            end
        end

        if runningKernelMatches?
            running = File.open(filename: Core::KernelReader::Default::Running) do |input|
                Core::KernelReader.extract(input: input, running: true)
            end

            if running
                validateKernelBytes(record: record, configuration: running)
                Core::Notification.runningSubProcess(message: CommandLine::Default::KernelRecoveredRunning)
                return running
            end
        end

        return nil
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Locates the saved configuration of the kernel that ISM last installed.
    # Example: version 6.18 uses boot/config-linux-6.18 inside the target root.
    private def installedKernelConfigPath : String
        return File.join(@hostSettings.targetPath, "boot", "config-#{publishedRelease}")
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
