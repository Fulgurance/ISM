class ISM::Software

    alias Trees = Core::Linux::Workspace
    @snapshotSource = false
    @handoff = ""
    @preserveEvidence = false
    @ownedAttempt = false
    @sourceSeal = ""
    @recordedInventory : String?
    @treeMethods = Hash(String, String).new

    def protectSources?
        !@toolPhase.empty? && @toolPhase != LocalTools::Default::Prepare
    rescue failure
        ISM::Error.propagate(failure)
    end

    def inSourceBuildPath(entry = Default::MainBuildDirectoryEntry) : String
        workspaceEntry(entry: entry, copy: true)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def activeSourcePath
        if @workingTrees.includes?(Default::MainBuildDirectoryEntry)
            return inSourceBuildPath
        end

        sourcePath
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def activeBuildPath
        if @workingTrees.includes?(Default::MainBuildDirectoryEntry)
            return inSourceBuildPath
        end

        buildPath
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def workspaceEntry(entry : String, copy : Bool) : String
        unless Default::EntryPattern.matches?(entry)
            raise ArgumentError.new(Default::Refused)
        end

        root = copy ? Default::WorkingRoot : Default::BuildRoot
        entries = copy ? @workingTrees : @buildEntries
        path = File.join(workspacePath, root, entry)
        physical = workspaceFile(path: path)

        unless entries.includes?(entry)
            if entries.size >= Core::Worker::Default::MaxDirectories || File.info?(physical, follow_symlinks: false)
                raise ArgumentError.new(Default::Refused)
            end

            Dir.mkdir_p(path: File.dirname(physical), mode: 0o700)

            if copy
                unless protectSources?
                    raise IO::Error.new(Default::Refused)
                end

                @treeMethods[entry] = Trees.copy(source: hostSourcePath, destination: physical, settings: Ism.buildSettings, snapshot: @snapshotSource)
            else
                Dir.mkdir(path: physical, mode: 0o700)
            end

            entries.add(entry)
        end

        unless File.info(path: physical, follow_symlinks: false).directory?
            raise IO::Error.new(Default::Refused)
        end

        path
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def placeSources(extracted, destination, main)
        if main && @snapshotSource

            Dir.each_child(dirname: extracted) do |part|
                File.rename(old_filename: File.join(extracted, part), new_filename: File.join(destination, part))
            end

            File.chmod(path: destination, permissions: 0o700)
        else
            File.rename(old_filename: extracted, new_filename: destination)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def checkpointTrees
        allowed = @treeMethods.select { |_, method| method == Core::Security::Policy::Default::Snapshot }.keys.map do |entry|
            File.join(".", Default::WorkingRoot, entry)
        end

        if @snapshotSource
            allowed << File.join(".", Default::SourcesDirectoryName)
        end

        allowed
    rescue failure
        ISM::Error.propagate(failure)
    end

    def workspaceInventory
        Core::Worker.inventory(path: hostWorkspacePath, allowed: checkpointTrees)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def handoffMessage(inventory : String)
        {Default::Handoff, hostWorkspacePath, information.fullVersionName, information.getEnabledPass,
         checkpointTrees, @treeMethods, inventory}.to_json
    rescue failure
        ISM::Error.propagate(failure)
    end

    def verifyHandoff
        unless @handoff.empty?
            @preserveEvidence = true
            Integrity.workspaceSignature(message: handoffMessage(inventory: workspaceInventory), signature: @handoff)
            @preserveEvidence = false
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # A saved baseline is only an expectation. The archive worker compares
    # its own complete inventory against it before completing the stream.
    def checkpointInventory
        if inventory = @recordedInventory
            Integrity.workspaceSignature(message: handoffMessage(inventory: inventory), signature: @handoff)
            return inventory
        end

        workspaceInventory
    rescue failure
        ISM::Error.propagate(failure)
    end

    def recordHandoff
        if Ism.buildSettings.workspaceIntegrity != Core::Security::Policy::Default::Off
            @preserveEvidence = true

            unless File.info?(hostSourcePath, follow_symlinks: false).try(&.directory?)
                raise IO::Error.new(Trees::Default::Invalid)
            end

            inventory = workspaceInventory
            digest = inventory.split[1]

            if !@sourceSeal.empty? && @sourceSeal != digest
                raise IO::Error.new(Trees::Default::Invalid)
            end

            @sourceSeal = digest
            @recordedInventory = inventory
            message = handoffMessage(inventory: inventory)
            @handoff = Integrity.workspaceSignature(message: message)

            if @ownedAttempt
                File.tempfile(prefix: ".inventory-", suffix: nil, dir: File.dirname(hostWorkspacePath)) do |file|
                    file.print({message, @handoff}.to_json)
                    file.flush
                    file.fsync
                    file.close
                    File.rename(old_filename: file.path, new_filename: hostWorkspacePath + Default::Sidecar)
                end
            end

            @preserveEvidence = false
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Installation tasks run under ISM's exclusive operation lock.
    private def recoverAttempts(parent : String)
        Dir.children(parent).sort.each do |name|
            path = File.join(parent, name)

            if name.ends_with?(Default::Retained) && Default::Attempt.matches?(name.rchop(Default::Retained))
                next
            end

            if name.ends_with?(Default::Sidecar) && Default::Attempt.matches?(name.rchop(Default::Sidecar))
                next
            end

            marker = path + Default::Sidecar
            info = File.info?(marker, follow_symlinks: false)

            unless Default::Attempt.matches?(name) && File.info(path, follow_symlinks: false).directory? &&
                   info && info.file? && info.size < Core::Worker::Default::MaxMessage
                raise IO::Error.new(Default::UnknownWork % path)
            end

            message, signature = Tuple(String, String).from_json(File.read(marker))

            Integrity.workspaceSignature(message: message, signature: signature)
            domain, tree, identity, pass, allowed, methods, expected = Tuple(String, String, String, String, Array(String), Hash(String, String), String).from_json(message)

            unless domain == Default::Handoff && tree == path && identity == information.fullVersionName
                raise IO::Error.new(Default::UnknownWork % path)
            end

            if pass != information.getEnabledPass
                next
            end

            unless Core::Worker.inventory(path: path, allowed: allowed) == expected
                raise IO::Error.new(Default::UnknownWork % path)
            end

            FileUtils.rm_r(path)
            File.delete(marker)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def createAttempt
        root = File.realpath(Ism.hostSettings.targetPath)

        [ISM::Path::SourcesDirectory.rstrip('/'), @information.port, @information.name, @information.version].each do |part|
            unless InstallationCheckpoint.safe?(part)
                raise IO::Error.new(Default::Refused)
            end

            root = File.join(root, part)

            unless File.info?(root, follow_symlinks: false)
                Dir.mkdir(path: root, mode: 0o700)
            end

            info = File.info(path: root, follow_symlinks: false)

            unless info.directory? && {LibC.geteuid.to_s, "0"}.includes?(info.owner_id) && (info.permissions.value & 0o022).zero?
                raise IO::Error.new(Default::UnknownWork % root)
            end
        end

        recoverAttempts(parent: root)
        Dir.mkdir(path: hostWorkspacePath, mode: 0o700)
        @ownedAttempt = true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def removeAttempt
        if !@ownedAttempt || @preserveEvidence || @analysisRoot || !File.info?(hostWorkspacePath, follow_symlinks: false)
            return
        end

        if File.symlink?(hostWorkspacePath)
            raise IO::Error.new(Default::Refused)
        end

        # Unprivileged recursive removal also handles empty owned subvolumes via rmdir.
        FileUtils.rm_r(hostWorkspacePath)
        File.delete?(hostWorkspacePath + Default::Sidecar)
        @ownedAttempt = false
    rescue failure
        ISM::Error.propagate(failure)
    end

end
