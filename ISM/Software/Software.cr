module ISM

    class Software

        delegate autoBuildKernel, autoDeployServices, to: Ism.hostSettings

        delegate targetPath, toolsPath, sourcesPath, targetTriplet,
                 triplet, architecture, operatingSystem, abi,
                 systemId, systemName, systemFullName, systemRelease, systemVersion, systemVersionId,
                 systemVariant, systemVariantId, systemBuildId, systemCodeName, systemCpeName,
                 systemAnsiColor, systemDescription, systemHomeUrl, systemSupportUrl,
                 systemBugReportUrl, systemPrivacyPolicyUrl, to: Ism.hostSettings

        delegate handleChroot, to: Ism.targetSystemInformation

        delegate version, name, versionName, passEnabled, to: @information

        delegate mainKernelName, mainKernelVersion,
                 selectedKernel, kernelIsSelected, cleanKernelSources,
                 loadNeededKernelOptions, generateKernelConfiguration, buildKernel,
                 installKernel, kernelSourcesPath, to: Ism

        @integrityStage : String? = nil
        @finishBootstrapSecurityMaps = false
        @removeCrossToolchain = false
        @bootstrapInstalledPaths = Array(String).new

        property analysisRoot : String?
        property measurementRecipe = String.new
        property information : Software::Information
        property mainSourceDirectoryName : String
        getter workingTrees = Set(String).new
        getter buildEntries = Set(String).new
        @attempt = Random::Secure.hex(16)

        def initialize(informationPath : String)
            @information = Software::Information.loadConfiguration(informationPath)
            @mainSourceDirectoryName = Default::SourcesDirectoryName
        end

        #Special function to improve performance (Internal use only)
        def changeFileModeNoChroot(path : String, mode : String)
            Core::Security.changeFileMode(path,mode)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def changeFileOwnerNoChroot(path : String, user : String, group : String)
            Core::Security.changeFileOwner(path,user,group)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def securityId : String
            return Core::Security::Default::Id.to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def recordCrossToolchainAsFullyBuilt
            @finishBootstrapSecurityMaps = true
            @removeCrossToolchain = File.realpath(Ism.hostSettings.targetPath) != "/"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def recordHandleChroot
            Ism.systemInformation.setHandleChroot(true)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def hostWorkspacePath : String
            if root = @analysisRoot
                return File.join(root, "work")
            end

            return "#{Ism.hostSettings.sourcesPath}#{@information.port}/#{@information.name}/#{@information.version}/#{@attempt}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def hostSourcePath : String
            return "#{hostWorkspacePath}/#{@mainSourceDirectoryName}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def hostBuildPath(entry = Default::MainBuildDirectoryEntry) : String
            File.join(hostWorkspacePath, Default::BuildRoot, entry)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def stagingPathNoChroot : String
            if root = @analysisRoot
                return File.join(root, "stage")
            end

            return "#{Ism.hostSettings.targetPath}#{@information.stagingPath}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def workspacePath : String
            if root = @analysisRoot
                return File.join(root, "work")
            end

            return Ism.targetSystemInformation.handleChroot ? "/#{ISM::Path::SourcesDirectory}#{@information.port}/#{@information.name}/#{@information.version}/#{@attempt}" : "#{Ism.hostSettings.sourcesPath}#{@information.port}/#{@information.name}/#{@information.version}/#{@attempt}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def sourcePath : String
            return "#{workspacePath}/#{@mainSourceDirectoryName}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def buildPath(entry = Default::MainBuildDirectoryEntry) : String
            workspaceEntry(entry: entry, copy: false)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def stagingPath : String
            if root = @analysisRoot
                return File.join(root, "stage")
            end

            return Ism.targetSystemInformation.handleChroot ? "/#{@information.stagingPath}" : "#{Ism.hostSettings.targetPath}#{@information.stagingPath}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirRecursiveFiles(*, path : String) : Array(String)
            files = Array(String).new
            directories = [path]

            while parent = directories.pop?
                dirContent(path: parent, matchHidden: true).each do |entry|
                    physical = workspaceFile(path: entry, link: true)
                    info = File.info(physical, follow_symlinks: false)

                    if info.directory?
                        directories << entry
                    elsif info.file?
                        files << entry
                    end
                end
            end

            return files
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirContent(path : String, matchHidden = false) : Array(String)
            checked = workspaceFile(path: path)

            if !Dir.exists?(checked)
                return Array(String).new
            end

            return Dir.children(checked).select { |entry| matchHidden || !entry.starts_with?('.') }.sort.map { |entry| File.join(path, entry) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareKernelSourcesInstallation
            staged = File.join(stagingPathNoChroot, Ism.hostSettings.targetPath)
            makeDirectoryNoChroot(File.join(staged, KernelHeaders::Default::SourcesDirectory))
            if Ism.exportsKernelHeaders(@information)
                KernelHeaders.generate(Ism, "#{workspacePath}/Sources") do |output|
                    KernelHeaders.stage(output, File.join(staged, KernelHeaders::Default::IncludeDirectory))
                end
            end

            moveFileNoChroot(path: "#{hostWorkspacePath}/Sources",
                             newPath: File.join(staged, KernelHeaders.sourceDirectory(@information)))

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Loads the recorded requirements before the kernel is configured.
        # Example: read an explicit CONFIG_EXPERT=n saved by a package installer.
        def setupChrootPermissions
            ISM::Core::Notification.setupChrootPermissions

            root = File.realpath(Ism.hostSettings.targetPath)

            if root == "/"
                raise ArgumentError.new(Default::ChrootOwnershipRequiresOfflineRoot)
            end

            mountGuard = Software::SecurityMetadata::MountGuard.new(root)

            unless mountGuard.allowsMetadata?(path: root)
                raise IO::Error.new(Software::SecurityMetadata::MountGuard::Default::ProtectedDestination % root)
            end

            Core::Security.runAsSuperUser(propagate: true) do
                Storage::Target.finishBootstrap(root: root, guard: mountGuard)
            end

            mountGuard.reportSweepExclusions

            excluded = mountGuard.sweepExclusions.to_set
            directories = [ISM::Path::SourcesDirectory, ISM::Path::ToolsDirectory,
                           ISM::Path::RuntimeDataDirectory, ISM::Path::TemporaryDirectory,
                           ISM::Path::SettingsDirectory, ISM::Path::LogsDirectory]

            directories.each do |entry|
                excluded << File.join(root, entry.rstrip('/'))
            end

            native = Core::Security.runAsSuperUser(propagate: true) do
                Core::Linux::Ownership.sweep(root: root, excluded: excluded)
            end

            ISM::Log.event(kind: "ownership", status: native ? "fchownat" : "find/chown")

            if native
                return
            end

            mountExclusions = mountGuard.sweepExclusions.map do |path|
                relativePath = ".#{path.lchop(root)}"
                pattern = relativePath.gsub(/[\\*?\[\]]/) { |character| "\\#{character}" }
                "-path #{Process.quote(pattern)} -prune -o"
            end.join(" ")

            # Keep workspace ownership and modes intact while preparing the system tree.
            setUpRoot = <<-COMMAND
            /usr/bin/find -P . #{mountExclusions} \
            -path ./#{ISM::Path::SourcesDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::ToolsDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::RuntimeDataDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::TemporaryDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::SettingsDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::LogsDirectory.rstrip('/')} -prune \
            -o '(' ! -uid 0 -o ! -gid 0 ')' -exec /usr/bin/chown --no-dereference root:root -- {} +
            COMMAND

            process = Core::Security.runAsSuperUser do
                ISM::Log.run(command: "/usr/bin/find", args: Process.parse_arguments(setUpRoot)[1..], chdir: root,
                             clear_env: true, env: Core::TaskWorkspace::Default::Environment)
            end

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "setupChrootPermissions",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Copy the resolver configuration after the virtual filesystems are ready.
        def prepareChrootNetwork
            ISM::Core::Notification.prepareChrootNetwork

            destination = File.join(Ism.hostSettings.targetPath, "etc/resolv.conf")
            process = Ism.hostTool(executable: "/usr/bin/cp",
                                           arguments: ["--dereference", "/etc/resolv.conf", destination],
                                           path: "/")

            if !process.success?
                raise IO::Error.new(Default::NetworkSetupFailure % process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep successful mounts available to later tasks. Roll back only mounts created here.
        protected def prepareChrootFileSystem
            mounts = ChrootMounts.new(root: Ism.hostSettings.targetPath)
            mounts.checkTargets

            ISM::Core::Security.unlockSystemAccess(commandLine: Ism)
            setupChrootPermissions
            applyBootstrapSecurityMaps(deferUnavailableAccounts: true)
            Ism.installationManager.not_nil!.request(Core::TaskChannel::Operation::RegisterInstalledShells)

            begin
                mounts.prepare
                prepareChrootNetwork
                ISM::Core::Security.lockSystemAccess(commandLine: Ism)
                completed = true
            ensure
                if !completed
                    mounts.rollback
                end
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Restores installed security metadata after the bootstrap ownership sweep.
        private def applyBootstrapSecurityMaps(deferUnavailableAccounts : Bool)
            Core::Notification.applyBootstrapSecurityMaps(deferUnavailableAccounts: deferUnavailableAccounts)
            Core::Security.runAsSuperUser do
                metadata = Software::SecurityMetadata.new(Ism, reportSkippedMounts: false)
                metadata.applyInstalledMaps(softwares: Ism.completedInstalledSoftwares,
                                            currentMap: @information.securityMap,
                                            currentPaths: @bootstrapInstalledPaths,
                                            deferUnavailableAccounts: deferUnavailableAccounts)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def setup
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        getter sourceLimits = Hash(String, String).new

        getter sourceDigests = Hash(String, String).new

        private def sourceFile(name)
            file = name == information.archiveName ? Default::SourcesArchiveName : name

            File.join(hostWorkspacePath, file)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def archiveInput?(name)
            name == information.archiveName || Mirror.selection(software: @information).fetch(name, false)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def stageSources
            unless @analysisRoot
                cleanWorkDirectoryPath
            end

            unless sourceDigests.has_key?(information.archiveName)
                raise IO::Error.new(Mirror::Default::Failed)
            end

            sourceDigests.each do |name, checksum|
                if archiveInput?(name: name)
                    unless sourceLimits.has_key?(name)
                        raise IO::Error.new(Mirror::Default::Invalid % name)
                    end

                    next
                end

                input = Core::Security.runAsSuperUser(propagate: true) { Mirror.openArchive(digest: checksum) }

                begin
                    File.tempfile(Default::InstallationFilePrefix, dir: hostWorkspacePath) do |destination|
                        IO.copy(input, destination)
                        destination.flush
                        File.rename(destination.path, sourceFile(name: name))
                    end
                ensure
                    input.close
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def check
            Core::Notification.check(@information)

            sourceDigests.each do |name, checksum|
                if archiveInput?(name: name)
                    input = Core::Security.runAsSuperUser(propagate: true) { Mirror.openArchive(digest: checksum) }

                    begin
                        unless sourceLimits.has_key?(name) && Digest::SHA512.new.update(input).hexfinal == checksum
                            raise IO::Error.new(Mirror::Default::Invalid % name)
                        end
                    ensure
                        input.close
                    end

                    next
                end

                path = sourceFile(name: name)

                unless File.info(path, follow_symlinks: false).file? && InstallationCheckpoint.digest(path) == checksum
                    raise IO::Error.new(Mirror::Default::Invalid % name)
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def additionalSource(*, file : String)
            selected = Mirror.selection(software: @information)

            unless selected.has_key?(file) && sourceDigests.has_key?(file)
                raise ArgumentError.new(Default::InvalidAddition % file)
            end

            File.join(workspacePath, selected[file] ? Mirror::Default::Unpacked + file : file)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def unpackSources
            Core::Notification.extract(@information)

            files = [information.archiveName] + Mirror.selection(software: @information).select { |_, unpack| unpack }.keys
            capacity = Core::Parallelism.sample
            cpu = capacity ? capacity[1].clamp(1, Mirror::Default::MaxThreads).to_i : 1
            memory = capacity ? capacity[3] : Mirror::Default::DecoderBudget
            parallel = Math.min(cpu, (memory // Mirror::Default::DecoderBudget).clamp(1, Mirror::Default::MaxExtractions).to_i)
            bytes = files.sum(0_i64) { |file| sourceLimits[file].split(',')[2].to_i64 }

            if Core::Linux::Filesystem.capacity(path: hostWorkspacePath).available < bytes
                raise IO::Error.new("Insufficient space for extracted sources. Need at least #{bytes} bytes")
            end

            Core::TaskProgram.withProgram(name: Core::TaskProgram::Default::Extraction) do |program|
                files.each_slice(parallel) do |batch|
                    finished = Channel(Exception?).new(batch.size)
                    threads = cpu // batch.size

                    batch.each do |file|
                        spawn do
                            begin
                                main = file == information.archiveName
                                name = main ? Default::SourcesDirectoryName.rstrip('/') : Mirror::Default::Unpacked + file

                                unpackDirectory(file: file, destination: File.join(hostWorkspacePath, name), program: program,
                                                threads: threads, expected: main ? information.versionName : nil)
                                finished.send(nil)
                            rescue failure
                                finished.send(failure)
                            end
                        end
                    end

                    errors = Array.new(batch.size) { finished.receive }.compact

                    unless errors.empty?
                        raise errors.first
                    end
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def unpackDirectory(file, destination, program, threads, expected = nil)
            if expected && !@analysisRoot
                @snapshotSource = Trees.subvolume(path: destination, request: Trees::Default::Create)
            end

            parent = expected && @snapshotSource ? destination : hostWorkspacePath
            temporary = File.join(parent, "#{Default::InstallationFilePrefix}#{Random::Secure.hex(16)}")

            Dir.mkdir(temporary, 0o700)

            begin
                extractArchive(file: file, destination: temporary, program: program, threads: threads)

                children = Dir.children(temporary)

                unless children.size == 1 && (!expected || children.first == expected)
                    raise IO::Error.new(Default::MissingAdditionDirectory % file)
                end

                extracted = File.join(temporary, children.first)

                unless File.info(extracted, follow_symlinks: false).directory? && ((expected && @snapshotSource) || !File.info?(destination, follow_symlinks: false))
                    raise IO::Error.new(Default::MissingAdditionDirectory % file)
                end

                placeSources(extracted: extracted, destination: destination, main: !expected.nil?)
            ensure
                FileUtils.rm_rf(temporary)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def extractArchive(file, destination, program, threads)
            checksum = sourceDigests[file]
            args = [Process.pid.to_s, Core::Security::Default::Id.to_s, threads.to_s, checksum, sourceLimits[file]]
            input = Core::Security.runAsSuperUser(propagate: true) { Mirror.openArchive(digest: checksum) }

            begin
                child = Core::Security.runAsSuperUser(propagate: true) do
                    ISM::Core::Operation.launch(command: program, args: args, chdir: destination, input: input, clear_env: true, error: Process::Redirect::Inherit)
                end

                unless child.wait.success?
                    raise IO::Error.new(Mirror::Default::Invalid % file)
                end
            ensure
                input.close
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        # Validate every pair before modifying the source, then record only successful applications.
        # Example: the same release can have a different selection in Pass1.
        def patch
            ISM::Core::Notification.patch(@information)
            entries = PatchInformation.plan(software: @information)
            @information.appliedPatches.clear

            entries.each do |entry|
                applyPatch(entry: entry)
                @information.appliedPatches << entry.record

                if entry.local
                    title = entry.information.title.each_char.first(72).join
                    Core::InstallationOutput.signalTaskNotification(event: "#{Core::InstallationOutput::Default::LocalPatchEvent}#{title}")
                end
            end

            SourceVerification.verify(root: hostSourcePath, entries: entries, records: @information.appliedPatches)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Feed verified bytes directly to patch. No filename is interpreted by a shell.
        private def applyPatch(entry : PatchInformation::Entry)
            Core::Notification.applyingPatch(entry: entry)
            process = Ism.hostTool(executable: "patch",
                                           arguments: ["--batch", "--forward", "-p#{entry.information.stripLevel}"],
                                           path: hostSourcePath,
                                           input: IO::Memory.new(entry.content),
                                           quiet: true)

            if !process.success?
                raise IO::Error.new(PatchInformation::Default::Failed % entry.information.id)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepare
            ISM::Core::Notification.prepare(@information)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def copyFileNoChroot(path : String, targetPath : String)
            FileUtils.cp(path, targetPath)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def copyDirectoryNoChroot(path : String, targetPath : String)
            FileUtils.cp_r(path, targetPath)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def deleteFileNoChroot(path : String)
            FileUtils.rm(path)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def moveFileNoChroot(path : String, newPath : String)
            FileUtils.mv(path, newPath)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def makeDirectoryNoChroot(path : String)
            FileUtils.mkdir_p(path)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def deleteDirectoryNoChroot(path : String)
            FileUtils.rm_r(path)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def addMissingFileContent(path : String, data : String)
            file = workspaceFile(path: path)

            if !File.exists?(file) || !SourceVerification.read(root: File.dirname(file), path: File.basename(file)).includes?(data)
                appendToFile(path: path, data: data)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceFileText(path : String, text : String, newText : String)
            rewriteLines(path: path) { |line, index| line.gsub(text) { newText } }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceMatchingFileLine(path : String, text : String, newLine : String)
            rewriteLines(path: path) do |line, index|
                if line.includes?(text)
                    newLine + "\n"
                else
                    line
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceFileTextAtLine(path : String, text : String, newText : String,lineNumber : UInt64)
            rewriteLines(path: path) do |line, index|
                if index == lineNumber
                    line.sub(text) { newText }
                else
                    line
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteFileLine(path : String, lineNumber : UInt64)
            rewriteLines(path: path) do |line, index|
                if index == lineNumber
                    String.new
                else
                    line
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def writeFile(path : String, data : String)
            Core::FileWorker.write(path: workspaceFile(path: path), data: data, append: false)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def appendToFile(path : String, data : String)
            Core::FileWorker.write(path: workspaceFile(path: path), data: data, append: true)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def appendFromFile(path : String, fromPath : String)
            Core::FileWorker.copy(source: workspaceFile(path: fromPath), destination: workspaceFile(path: path), append: true)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def replaceTextInFiles(path : String, filename : String, text : String, newText : String)
            dirRecursiveFiles(path: path).each do |file|
                if File.basename(file) == filename
                    replaceFileText(path: file, text: text, newText: newText)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteMatchingFiles(path : String, extensions = Array(String).new)
            dirRecursiveFiles(path: path).each do |file|
                if extensions.includes?(File.extname(file).lchop('.'))
                    deleteFile(path: file)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createSymlink(target : String, path : String, type : Symbol)
            if path != "#{targetPath}#{Default::LoaderLink}" || Default::RootLinks[name]? != target || !passEnabled
                workspaceFile(path: path, link: true)
            end

            if type == :hardLink
                workspaceFile(path: target)
            end

            command = String.new

            case type
            when :hardLink
                command = "ln"
            when :symbolicLink
                command = "ln -s"
            when :symbolicLinkByOverwrite
                symlinkRealPath = (Ism.targetSystemInformation.handleChroot ? "#{Ism.hostSettings.targetPath}/#{path}" : "/#{path}")

                if File.symlink?(symlinkRealPath)
                    deleteFileNoChroot(symlinkRealPath)
                end

                command = "ln -sf"
            else
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createSymlink",
                                errorTitle: "Unknown link type",
                                error: "The requested link type does not exist")
            end

            requestedCommands = "#{command} -- #{Process.quote(target)} #{Process.quote(path)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createSymlink",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createFile(path : String)
            requestedCommands = "touch -- #{fileArgument(path: path)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def copyFile(path : String, targetPath : String)
            sources = Process.parse_arguments(fileArgument(path: path, pattern: true))
            destination = workspaceFile(path: targetPath)
            directory = Dir.exists?(destination)

            if sources.size > 1 && !directory
                raise IO::Error.new(Default::Unexpected % targetPath)
            end

            pairs = sources.map do |source|
                target = directory ? File.join(targetPath, File.basename(source)) : targetPath

                {workspaceFile(path: source), workspaceFile(path: target)}
            end

            Core::FileWorker.transfer(pairs: pairs)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def copyDirectory(path : String, targetPath : String)
            requestedCommands = "cp -r -- #{fileArgument(path: path, pattern: true)} #{fileArgument(path: targetPath)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyDirectory",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def moveFile(path : String, newPath : String)
            requestedCommands = "mv -- #{fileArgument(path: path, link: true, pattern: true)} #{fileArgument(path: newPath)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "moveFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createDirectory(path : String)
            requestedCommands = "mkdir -p -- #{fileArgument(path: path)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createDirectory",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteDirectory(path : String)
            requestedCommands = "rm -r -- #{fileArgument(path: path, link: true)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteDirectory",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteFile(path : String)
            requestedCommands = "rm -- #{fileArgument(path: path, link: true, pattern: true)}"

            process = Ism.executeCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end



        private def runFile(file : String, arguments = String.new, path = String.new, environment = Hash(String, String).new)
            Ism.runFile(file: file, arguments: arguments, path: path, environment: environment, installerOutput: true)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runTarCommand(arguments = String.new, path = String.new)
            requestedCommands = "tar #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runTarCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def get(*, variable : String) : String
            return Ism.getResolvedBuildVariable(variable: variable)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runCmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)

            environment = Ism.commandEnvironment(explicit: environment)

            executable = Ism.getResolvedBuildVariable(variable: "CMAKE")
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCmakeCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runQmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            executable = Ism.getResolvedBuildVariable(variable: "QMAKE")
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runQmakeCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runMesonCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            variable = ProvidedEnvironmentVariable::Default::Meson
            executable = Ism.getResolvedBuildVariable(variable: variable)
            environment = Ism.commandEnvironment(explicit: environment)
            environment[variable] = executable
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMesonCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runNinjaCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)

            environment = Ism.commandEnvironment(explicit: environment)
            options = parallelArguments(arguments, path, true)
            requestedCommands = "ninja #{options}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runNinjaCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runAutoconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            requestedCommands = "autoconf #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAutoconfCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runAutoreconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            requestedCommands = "autoreconf #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAutoreconfCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end


        def decompressFile(*, file : String, path : String)
            if !LocalTools.safeRelative(path: file) || !file.ends_with?(LocalTools::Default::GzipSuffix) ||
               !File.file?(workspaceFile(path: File.join(path, file)))
                raise ArgumentError.new(Default::Refused)
            end

            requestedCommands = LocalTools::Default::Decompress % Process.quote(file)

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "decompressFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Run the staged program with a private trust configuration supplied by the port.
        # An empty anchor directory must not expose certificates from the running system.
        def prepareCertificateStore(*, configuration : String, nss : Bool)
            stage = stagedPath
            executable = File.join(stage, Publication::Default::CertificateProgram)
            arguments = ["-D", stage, "-C", File.join(configuration, Publication::Default::CertificateData)]
            requiredFiles = Publication::Default::CertificateFiles.dup

            unless @toolPhase == LocalTools::Default::Stage
                raise ArgumentError.new(Default::Refused)
            end

            workspaceFile(path: configuration)
            workspaceFile(path: arguments.last)
            workspaceFile(path: executable)

            if !handleChroot && targetPath != "/"
                arguments << "-l" << File.join(targetPath, Publication::Default::LocalCertificates)
            end
            if nss
                arguments << "-n"
                requiredFiles.concat(Publication::Default::NssFiles)
            end

            environment = ["/usr/bin/env", "-i", "PATH=/usr/bin:/usr/sbin:/bin:/sbin",
                           "HOME=#{configuration}", "XDG_CONFIG_HOME=#{configuration}"]
            checkedCommand(command: Process.quote(executable), path: Default::Separator, api: {{@def.name.stringify}})
            probe = Process.quote(environment + ["trust", "list", "--filter=ca-anchors"])
            output = IO::Memory.new
            status = Ism.executeCommand(command: probe, output: output)

            if !status.success? || !output.empty?
                raise IO::Error.new(Default::MakeCaIsolationFailure)
            end

            checkedCommand(command: Process.quote(executable), path: Default::Separator, api: {{@def.name.stringify}})

            command = Process.quote(environment + [executable] + arguments)
            process = Ism.executeCommand(command: command, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareCertificateStore",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: Default::MakeCaFailure,
                                failedProcess: process)
            end

            # Some extraction failures leave an empty bundle even with a zero exit status.
            requiredFiles.each do |relative|
                path = File.join(stagingPathNoChroot, Ism.hostSettings.targetPath, relative)

                if !File.file?(path) || File.size(path) == 0
                    raise IO::Error.new(Default::MissingCertificateOutput % relative)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runCargoCommand(arguments : String, path = String.new, environment = Hash(String, String).new)
            executable = Ism.getResolvedBuildVariable(variable: "CARGO")
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: commandSettings(environment), installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCargoCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def compileCSource(*, source : String, output : String, type : Symbol)
            if type != :build || !LocalTools.safeRelative(path: source) || !LocalTools.safeRelative(path: output)
                raise ArgumentError.new(LocalTools::Default::Invalid)
            end

            path = inSourceBuildPath
            inputFile = workspaceFile(path: File.join(path, source))
            outputFile = workspaceFile(path: File.join(path, output))

            if !File.file?(inputFile) || File.info?(outputFile, follow_symlinks: false)
                raise ArgumentError.new(Default::CompilerOutput)
            end

            requestedCommands = LocalTools::Default::Compiler % {Process.quote(source), Process.quote(output)}

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "compileCSource",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runZicCommand(arguments : String, path = String.new)
            requestedCommands = "zic #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.executeCommand( command: requestedCommands,
                                            installerOutput: true,
                                            path: path)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runZicCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def configure
            ISM::Core::Notification.configure(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def build
            ISM::Core::Notification.build(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def runPerlMakefileCommand(path = String.new)
            executable = Ism.getResolvedBuildVariable(variable: "PERL")
            requestedCommands = "#{Process.quote(executable)} Makefile.PL"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPerlMakefileCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runMakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)

            environment = Ism.commandEnvironment(explicit: environment)
            checkBootstrap(operation: LocalTools::Default::Make)
            environment = commandSettings(environment)
            options = parallelArguments(arguments, path, false)
            requestedCommands = "make #{options}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.executeCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMakeCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareInstallation
            ISM::Core::Notification.prepareInstallation(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def recordInstallationInformation : Tuple(UInt128, UInt128, UInt128, UInt128)
            directoryNumber = UInt128.new(0)
            symlinkNumber = UInt128.new(0)
            fileNumber = UInt128.new(0)
            totalSize = UInt128.new(0)

            filesList = Dir.glob(["#{stagingPathNoChroot}/**/*"], match: :dot_files)

            directoryNumber = UInt128.new(0)
            symlinkNumber = UInt128.new(0)
            fileNumber = UInt128.new(0)
            totalSize = UInt128.new(0)

            filesList.each do |entry|

                finalDestination = "/#{entry.sub(stagingPathNoChroot,"")}"

                if File.directory?(entry)
                    if !Dir.exists?(finalDestination)
                        directoryNumber += 1
                    end
                else
                    if File.symlink?(entry)
                        symlinkNumber += 1
                    else
                        fileNumber += 1
                        totalSize += File.size(entry)
                    end
                end

            end

            return directoryNumber, symlinkNumber, fileNumber, totalSize

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def updateSystemCache
            ISM::Core::Notification.updateSystemCache

            Ism.refreshLibraryCache
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Publish a staged regular file without overwriting an inode used by running processes.
        # Example: a new library replaces the old pathname while existing readers keep the old file.
        # Only files in this publication with the same security policy may share a copy.
        private def publishRegular(source, destination, descriptor, metadata, links)
            unless LibC.lstat(source, out stat) == 0 && stat.st_mode & LibC::S_IFMT == LibC::S_IFREG
                raise IO::Error.new(Integrity::Default::Changed % source)
            end

            key = {stat.st_dev.to_u64, stat.st_ino.to_u64}
            previous = links[key]?

            if !previous && stat.st_nlink == 1
                installRegularFile(source: source, destination: destination, descriptor: descriptor, metadata: metadata)
                return
            end

            policy = descriptor.try(&.toData).to_s

            if previous && previous[1] == policy
                anchor, _, original = previous
                temporary = File.tempname(prefix: Default::InstallationFilePrefix, suffix: nil, dir: File.dirname(destination))

                begin
                    File.link(old_path: anchor, new_path: temporary)
                rescue failure : File::Error
                    if failure.os_error != Errno::EXDEV
                        raise failure
                    end

                    publishInstallationCopy(source: source, destination: destination, descriptor: descriptor, metadata: metadata)

                    if metadata && descriptor
                        metadata.applyLabel(path: destination, label: descriptor.selinux.label)
                    end

                    File.delete(path: source)
                    return
                end

                begin
                    unless File.info(path: temporary, follow_symlinks: false).same_file?(original)
                        raise IO::Error.new(Integrity::Default::Changed % anchor)
                    end

                    File.rename(old_filename: temporary, new_filename: destination)
                    File.delete(path: source)
                ensure
                    File.delete?(path: temporary)
                end
            else
                publishInstallationCopy(source: source, destination: destination, descriptor: descriptor, metadata: metadata)

                if metadata && descriptor
                    metadata.applyLabel(path: destination, label: descriptor.selinux.label)
                end

                File.delete(path: source)
                links[key] = {destination, policy, File.info(path: destination, follow_symlinks: false)}
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def installRegularFile(source : String, destination : String,
                                       descriptor : Software::SecurityDescriptor?, metadata : Software::SecurityMetadata?)
            if !metadata || !descriptor
                if renameStagedFile(source: source, destination: destination)
                    return
                end
            end

            publishInstallationCopy(source: source, destination: destination, descriptor: descriptor, metadata: metadata)

            if metadata && descriptor
                metadata.applyLabel(destination, descriptor.selinux.label)
            end

            File.delete(source)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Return false only when the staged file must cross a filesystem boundary.
        # Example: a separate /tmp mount requires a copy into the destination directory.
        private def renameStagedFile(source : String, destination : String) : Bool
            File.rename(source, destination)
            return true

            rescue exception : File::Error
                if exception.os_error != Errno::EXDEV
                    raise exception
                end

                return false
        end

        # Prepare the contents and permissions beside the destination before one atomic rename.
        # Example: a failed copy leaves the previous executable available and the staged file intact.
        private def publishInstallationCopy(source : String, destination : String,
                                            descriptor : Software::SecurityDescriptor?, metadata : Software::SecurityMetadata?)
            File.tempfile(Default::InstallationFilePrefix, nil, dir: File.dirname(destination)) do |temporary|
                begin
                    File.open(source, "rb") do |input|
                        IO.copy(input, temporary)
                    end

                    temporary.close
                    information = File.info(source)
                    File.utime(information.modification_time, information.modification_time, temporary.path)

                    if metadata && descriptor
                        metadata.apply(temporary.path, descriptor, label: false)
                    else
                        File.chmod(temporary.path, information.permissions)
                    end

                    File.rename(temporary.path, destination)
                rescue exception
                    File.delete?(temporary.path)
                    raise exception
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def installStagedSymlink(source : String, destination : String, privileged : Bool)
            if privileged
                File.chown(source, 0, 0, follow_symlinks: false)
            end
            File.rename(source, destination)

            rescue exception : File::Error
            unless exception.os_error == Errno::EXDEV
                raise exception
            end

            temporaryDirectory = File.tempname(".ism-link-", nil, dir: File.dirname(destination))
            Dir.mkdir(temporaryDirectory, 0o700)
            begin
                linkPath = File.join(temporaryDirectory, "link")
                File.symlink(File.readlink(source), linkPath)
                File.rename(linkPath, destination)
                File.delete(source)
            ensure
                FileUtils.rm_r(temporaryDirectory)
            end
        end

        #Special function to improve performance (Internal use only)
        @defaultSymlinks = Hash(String, Tuple(String, String?)).new
        @replaceableInstalledSymlinks = Set(String).new

        # Offers a link to the newest installed release of this package in an optional major or minor series.
        def declareDefaultSymlink(path : String, target : String, versionSeries : Int32 | String | Nil = nil)
            if !path.starts_with?(File::SEPARATOR) || path != File.expand_path(path) || path == File::SEPARATOR_STRING || target.empty?
                raise ArgumentError.new(ISM::Software::Default::InvalidDefaultSymlinkText)
            end

            series = versionSeries.try(&.to_s)

            if series && !series.matches?(ISM::Software::Default::DefaultSymlinkVersionSeriesPattern)
                raise ArgumentError.new(ISM::Software::Default::InvalidDefaultSymlinkSeriesText % {series.inspect})
            end

            @defaultSymlinks[path] = {target, series}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def stageDefaultSymlinks(stagedRoot : String)
            if @defaultSymlinks.empty?
                return
            end

            current = @information.versionRank
            replacedName = Ism.replacedVersion(software: @information).try { |entry| entry.fullVersionName }

            installedVersions = Ism.completedInstalledSoftwares.select do |software|
                software.fullName == @information.fullName && software.fullVersionName != replacedName
            end

            currentSeries = [@information.versionFamily, @information.versionFamily.partition('.').first]

            stagedRootPrefix = "#{stagedRoot}#{File::SEPARATOR_STRING}"

            @defaultSymlinks.each do |path, (target, series)|
                if series && !currentSeries.includes?(series)
                    next
                end

                newerRelease = installedVersions.any? do |version|
                    version.versionRank > current && (series.nil? || series == version.versionFamily || series == version.versionFamily.partition('.').first)
                end

                if !newerRelease
                    linkPath = File.join(stagedRoot, path.lchop(File::SEPARATOR))
                    targetPath = File.expand_path(target, File.dirname(path))
                    stagedTarget = File.join(stagedRoot, targetPath.lchop(File::SEPARATOR))

                    if !File.exists?(stagedTarget) || !File.realpath(stagedTarget).starts_with?(stagedRootPrefix)
                        raise IO::Error.new(ISM::Software::Default::DefaultSymlinkTargetMustBeStagedText % {path, target})
                    end

                    parent = File.dirname(linkPath)
                    existingParent = parent

                    until Dir.exists?(existingParent)
                        existingParent = File.dirname(existingParent)
                    end

                    resolvedParent = File.realpath(existingParent)

                    if resolvedParent != stagedRoot && !resolvedParent.starts_with?(stagedRootPrefix)
                        raise IO::Error.new(ISM::Software::Default::DefaultSymlinkParentOutsideStagingText % {path})
                    end

                    Dir.mkdir_p(parent)
                    File.symlink(target, linkPath)
                    @replaceableInstalledSymlinks.add(path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Allows the installer to take ownership of a staged symlink from an older release.
        def allowInstalledSymlinkReplacement(path : String)
            if !path.starts_with?(File::SEPARATOR) || path != File.expand_path(path) || path == File::SEPARATOR_STRING
                raise ArgumentError.new(ISM::Software::Default::InvalidInstalledSymlinkPathText % {path.inspect})
            end

            @replaceableInstalledSymlinks.add(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks permissions to replace named symlinks before moving any staged entry.
        private def checkInstalledSymlinkReplacements(stagedRoot : String, targetRoot : String)
            @replaceableInstalledSymlinks.each do |path|
                relativePath = path.lchop(File::SEPARATOR)
                stagedPath = File.join(stagedRoot, relativePath)
                destination = File.join(targetRoot, relativePath)

                if !File.symlink?(stagedPath)
                    raise IO::Error.new(ISM::Software::Default::InstalledSymlinkReplacementMustBeStagedText % {path})
                end

                owners = Ism.installedSoftwares.select do |software|
                    software.installedFilePaths.includes?(path)
                end

                currentVersion = @information.versionRank
                replacedName = Ism.replacedVersion(software: @information).try { |entry| entry.fullVersionName }

                allowed = owners.all? do |owner|
                    owner.fullName == @information.fullName &&
                        (owner.versionRank <= currentVersion || owner.fullVersionName == replacedName)
                end

                existing = File.info?(destination, follow_symlinks: false)

                if !allowed || (existing && (!existing.symlink? || owners.empty?))
                    raise IO::Error.new(ISM::Software::Default::CannotReplaceInstalledSymlinkText % {path})
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def publish(preserveLibtoolArchives = false)
            unless Ism.installationManager
                Storage::Registry.verify
            end

            @integrityStage = Publication.transition(software: @information)

            if stage = @integrityStage
                Ism.verifyBootstrapStage(stage: stage)
            end

            ISM::Core::Notification.install(@information)

            handleChroot = Ism.targetSystemInformation.handleChroot
            condition = handleChroot || Ism.hostSettings.targetPath == "/"

            if manager = Ism.installationManager
                manager.request(Core::TaskChannel::Operation::OpenPublication)
            elsif handleChroot
                ISM::Core::Security.unlockSystemAccess(commandLine: Ism)
            end

            targetRoot = File.realpath(Ism.hostSettings.targetPath)
            stagedRoot = File.expand_path("#{stagingPathNoChroot}/#{Ism.hostSettings.targetPath}").rstrip('/')
            stageDefaultSymlinks(stagedRoot: stagedRoot)
            # Publish the header set together with its ownership transfer.
            if self.is_a?(KernelSourcesSoftware)
                headers = Ism.prepareHeaderTransfer(@information, stagedRoot)
            end

            fileList = Dir.glob(["#{stagedRoot}/**/*"], match: :dot_files).sort

            if headers
                prefix = File.join(stagedRoot, KernelHeaders::Default::IncludeDirectory)

                fileList.reject! { |entry| entry == prefix || entry.starts_with?("#{prefix}/") }
            end
            Integrity.guard(staged: stagedRoot, files: fileList)
            Ism.registry.guardFiles(targetRoot, stagedRoot, fileList, @information.fullVersionName)
            replaced = Ism.replacedVersion(software: @information)
            previousFiles = previousInstalledFiles(replaced: replaced)
            predecessor = replaced

            if File.file?(@information.installedFilePath)
                predecessor = Information.loadConfiguration(path: @information.installedFilePath)
            end

            if prior = predecessor
                @information.configurationChanges = prior.configurationChanges.dup
                @information.configurationHistory = prior.configurationHistory.dup
            else
                @information.configurationChanges.clear
                @information.configurationHistory.clear
            end

            declared = Configuration::Lifecycle.declared(software: @information)
            descriptors = [] of Configuration::ConfigFile
            deleted = [] of Information::InstalledFile

            unless @information.passEnabled
                Core::Security.runAsSuperUser(validCondition: condition) do
                    descriptors = Configuration::Lifecycle.defaults(software: @information, staged: stagedRoot)
                    Configuration::Lifecycle.inspectUpgrade(software: @information, replaced: predecessor, staged: stagedRoot, previous: previousFiles)
                end
            end
            Ism.libraryProviders.clearSelection
            if condition && !@information.passEnabled
                stageLibraryProviders(targetRoot: targetRoot, stagedRoot: stagedRoot, fileList: fileList,
                                      previousFiles: previousFiles, replaced: replaced)
            end

            installedPaths = Hash(String, String).new
            securityMap = (condition && !fileList.empty?) ? @information.securityMap : nil

            securityMetadata = securityMap ? Software::SecurityMetadata.new(Ism) : nil

            securityEntries = Hash(Tuple(String, String?), Software::SecurityDescriptor).new
            securityMapNoticePending = handleChroot && !securityMetadata.nil?

            unless fileList.empty?
                mountGuard = securityMetadata.try { |metadata| metadata.mountGuard } ||
                             Software::SecurityMetadata::MountGuard.new(targetRoot)

                fileList.each do |entry|
                    if installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                        destination, _ = stagedInstallationPath(entry, stagedRoot, targetRoot)
                        mountGuard.checkDestination(path: destination)
                    end
                end
            end

            stripping = Stripping.new(@information.resources["STRIPPING"]?)

            if stripping.enabled
                ISM::Core::Notification.stripFiles
                stripping.run(stagedRoot, fileList, Ism.hostSettings.architecture)
            end

            preservedConfigurations = Hash(String, String?).new
            publishedLinks = Hash(Tuple(UInt64, UInt64), Tuple(String, String, File::Info)).new

            Ism.retiringLibraries.clear
            Ism.libraryInspectionIncomplete = false

            if !@information.passEnabled && !previousFiles.empty?
                compareInstalledLibraries(targetRoot: targetRoot, stagedRoot: stagedRoot, previousFiles: previousFiles,
                                          fileList: fileList, preserveLibtoolArchives: preserveLibtoolArchives)
            end

            Core::Security.runAsSuperUser(validCondition: condition) do
                otherVersionsFiles = retainedOwnerPaths(replaced: replaced, fileList: fileList, stagedRoot: stagedRoot)
                previousVersionFiles = previousFiles.keys.to_set
                previousVersionFiles.concat(Ism.libraryProviders.links)
                checkInstalledSymlinkReplacements(stagedRoot: stagedRoot, targetRoot: targetRoot)
                if !@replaceableInstalledSymlinks.empty?
                    paths = @replaceableInstalledSymlinks.map { |path| File.join(stagedRoot, path.lchop('/')) }

                    fileList = (fileList - paths) + paths
                end
                if !Ism.libraryProviders.links.empty?
                    links = Ism.libraryProviders.links.map { |link| File.join(stagedRoot, link.lchop('/')) }

                    fileList = (fileList - links) + links
                end

                sharedPaths = checkOtherVersionPaths(fileList: fileList, ownedPaths: otherVersionsFiles, replacedName: replaced.try(&.fullVersionName),
                                                    stagedRoot: stagedRoot, targetRoot: targetRoot,
                                                    preserveLibtoolArchives: preserveLibtoolArchives)

                fileList.each do |entry|
                    unless installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                        next
                    end

                    finalDestination, recordedFilePath = stagedInstallationPath(entry, stagedRoot, targetRoot)

                    previousFile = previousFiles[recordedFilePath]?
                    config = descriptors.find { |item| item.path == recordedFilePath }

                    managed = declared.includes?(recordedFilePath) || !!config
                    pinned = !!previousFile && Configuration::Lifecycle.pinned?(software: @information, path: recordedFilePath)

                    if (managed || pinned || recordedFilePath.starts_with?(Configuration::Lifecycle::Default::ConfigRoot)) && File.info(entry, follow_symlinks: false).file?
                        preservedConfigurations[recordedFilePath] = Integrity.retainDefault(logical: recordedFilePath, path: entry)
                    end

                    if (managed || recordedFilePath.starts_with?(Configuration::Lifecycle::Default::ConfigRoot)) && previousFile &&
                       previousFile.checksum && !File.info?(finalDestination, follow_symlinks: false)
                        missing = previousFile.clone
                        missing.distributedChecksum = preservedConfigurations[recordedFilePath]?
                        missing.kind = Integrity::Default::Missing
                        deleted << missing
                        sharedPaths << recordedFilePath
                        next
                    end

                    if pinned || preserveConfiguration(path: recordedFilePath, destination: finalDestination, previous: previousFile, managed: managed)
                        if config && predecessor && previousFile && !previousFile.adoptedConfiguration && !previousFile.generatedConfiguration &&
                           File.info?(finalDestination, follow_symlinks: false).try(&.file?) && File.realpath(finalDestination) == finalDestination
                            live = Configuration::Lifecycle.safeRead(path: finalDestination)
                            merged = Configuration::Lifecycle.merge(file: config, live: live, previous: predecessor, incoming: @information)

                            if merged != live
                                Configuration::Lifecycle.publishMerge(destination: finalDestination, original: live, merged: merged)
                            end
                        end

                        installedPaths[recordedFilePath] = finalDestination
                        sharedPaths << recordedFilePath
                        next
                    end

                    if sharedPaths.includes?(recordedFilePath)
                        installedPaths[recordedFilePath] = finalDestination
                        next
                    end

                    if  !File.info?(finalDestination, follow_symlinks: false) ||
                        previousVersionFiles.includes?(recordedFilePath) ||
                        otherVersionsFiles.includes?(recordedFilePath)
                        installedPaths[recordedFilePath] = finalDestination
                    end

                    if securityMetadata
                        finalDestination = securityMetadata.checkedPath(finalDestination)
                    end

                    staged = File.info(entry, follow_symlinks: false)

                    if targetRoot == "/" && !staged.directory?
                        rememberPreviousLibrary(path: finalDestination, recorded: recordedFilePath)
                    end

                    if staged.symlink?
                        installStagedSymlink(entry, finalDestination, condition)
                        next
                    end

                    descriptor = securityMap.try(&.descriptor(path: recordedFilePath, realPath: entry))

                    createDirectory = staged.directory? && !Dir.exists?(finalDestination)

                    if securityMapNoticePending && securityMetadata && descriptor && (staged.file? || createDirectory)
                        ISM::Core::Notification.applySecurityMap
                        securityMapNoticePending = false
                    end

                    if staged.directory?
                        if createDirectory
                            Dir.mkdir(finalDestination, 0o700)
                            if securityMetadata && descriptor
                                securityMetadata.apply(finalDestination, descriptor)
                            else
                                File.chmod(finalDestination, staged.permissions)
                            end
                        end
                    elsif staged.file?
                        publishRegular(source: entry, destination: finalDestination, descriptor: descriptor,
                                       metadata: securityMetadata, links: publishedLinks)
                    else
                        raise IO::Error.new("Unsupported staged file type: #{entry}")
                    end

                    if descriptor && (securityMap.try(&.exactTarget(descriptor)) || descriptor.capabilities.presence || !descriptor.acl.permissions.empty? || !descriptor.acl.defaultChildPermissions.empty?)
                        securityEntries[{recordedFilePath, descriptor.type}] = descriptor
                    end
                end

                if securityMap
                    # An exact rule can also describe a path created by internal maintenance.
                    securityMap.descriptors.each do |descriptor|
                        target = securityMap.exactTarget(descriptor)

                        if target && !sharedPaths.includes?(target) && !otherVersionsFiles.includes?(target)
                            securityEntries[{target, descriptor.type}] ||= descriptor
                        end
                    end
                end
            end

            #Update library cache
            updateSystemCache

            @bootstrapInstalledPaths = installedPaths.keys
            if predecessor && !@information.passEnabled
                Publication.withdraw(software: predecessor, removed: previousFiles.keys - installedPaths.keys)
            end

            publishOperations(paths: installedPaths.keys, previous: previousFiles.keys)
            maintainTarget

            finishBootstrap = targetRoot != "/" && @finishBootstrapSecurityMaps

            if finishBootstrap
                applyBootstrapSecurityMaps(deferUnavailableAccounts: false)
            end

            installedFiles = Core::Security.runAsSuperUser(validCondition: condition) do
                if securityMetadata && !finishBootstrap
                    securityMetadata = Software::SecurityMetadata.new(Ism)

                    securityEntries.each do |(target, type), descriptor|
                        path = File.join(targetRoot, target.lchop('/'))
                        info = File.info?(path, follow_symlinks: false)

                        if info && ((info.file? && type != "directory") || (info.directory? && type != "file"))
                            if securityMapNoticePending
                                ISM::Core::Notification.applySecurityMap
                                securityMapNoticePending = false
                            end
                            securityMetadata.apply(path, descriptor)
                        end
                    end
                end
                captureInstalledFiles(installedPaths: installedPaths)
            end

            # Keep the actual checksum for integrity checks and the staged checksum for future comparisons.
            installedFiles.each do |file|
                file.distributedChecksum = preservedConfigurations[file.path]?

                if original = previousFiles[file.path]?
                    if preservedConfigurations.has_key?(file.path)
                        file.adoptedConfiguration = original.adoptedConfiguration
                        file.generatedConfiguration = original.generatedConfiguration && file.distributedChecksum.nil?
                    end
                end
            end

            installedFiles.concat(deleted)

            if predecessor && !@information.passEnabled
                Configuration::Evolution.files(software: @information, previous: predecessor, records: installedFiles, descriptors: descriptors)
            end

            # A reinstall keeps the current export until the replacement is ready.
            if headers && headers.previous.try(&.fullVersionName) == @information.fullVersionName
                installedFiles.concat(previousFiles.values.select { |file| KernelHeaders.exported?(file.path) })
            end

            if Ism.removeObsoleteInstalledPaths(software: @information, installedFiles: installedFiles, privileged: condition)
                updateSystemCache
            end

            Ism.addInstalledSoftware(softwareInformation: @information,
                                     installedFiles: installedFiles,
                                     transferredSymlinks: @replaceableInstalledSymlinks)
            if headers
                Ism.publishKernelHeaders(headers)
                @information.installedFiles = Ism.installedSoftwares.find! { |item| item.fullVersionName == @information.fullVersionName }.installedFiles
            end
            if replaced && self.is_a?(KernelSourcesSoftware)
                Ism.refreshKernelSelection(replaced, @information)
            end

            if stage = @integrityStage
                Ism.verifyBootstrapStage(stage: stage, transition: true)
                @integrityStage = nil
            end

            if manager = Ism.installationManager
                manager.request(Core::TaskChannel::Operation::ClosePublication)
            elsif Ism.targetSystemInformation.handleChroot
                ISM::Core::Security.lockSystemAccess(commandLine: Ism)
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Protect every retained owner of a replacement path, including a third software.
        private def retainedOwnerPaths(replaced : Software::Information?, fileList : Array(String), stagedRoot : String) : Set(String)
            paths = Set(String).new
            replacing = Set(String).new

            if replaced
                replacing.concat(replaced.installedFilePaths)
                fileList.each do |entry|
                    replacing.add(entry.lchop(stagedRoot))
                end
            end

            replacedName = replaced.try { |entry| entry.fullVersionName }

            Ism.installedSoftwares.each do |software|
                if software.fullVersionName == @information.fullVersionName || software.fullVersionName == replacedName
                    next
                end

                if software.fullName == @information.fullName
                    paths.concat(software.installedFilePaths)
                elsif replaced
                    software.installedFiles.each do |file|
                        if replacing.includes?(file.path)
                            paths.add(file.path)
                        end
                    end
                end
            end

            return paths
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep edited configuration files when their contents differ from the recorded checksum.
        # Example: a local /etc/example.conf edit survives both an upgrade and a reinstall.
        private def preserveConfiguration(path : String, destination : String, previous : Software::Information::InstalledFile?, managed : Bool) : Bool
            if !previous || !(managed || path.starts_with?(Configuration::Lifecycle::Default::ConfigRoot))
                return false
            end

            current = Software::Information::InstalledFile.capture(path: path, installedPath: destination)

            if !current || !current.checksum
                return false
            end

            if previous.generatedConfiguration || previous.adoptedConfiguration
                return true
            end
            return current.checksum != (previous.distributedChecksum || previous.checksum)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Maps a staged entry to its destination and recorded path below the target root.
        private def stagedInstallationPath(entry : String, stagedRoot : String, targetRoot : String) : Tuple(String, String)
            recorded = entry.lchop(stagedRoot)
            return {File.join(targetRoot, recorded.lchop('/')), recorded}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Retains the existing libtool archive policy for preflight and installation.
        private def installableStagedEntry?(entry : String, preserveLibtoolArchives : Bool) : Bool
            return File.directory?(entry) || !entry.ends_with?(".la") || preserveLibtoolArchives
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Allows unchanged shared files and directories without rewriting another version's files.
        # Checks every shared path before the installation starts moving staged entries.
        private def checkOtherVersionPaths(fileList : Array(String), ownedPaths : Set(String), replacedName : String?, stagedRoot : String, targetRoot : String, preserveLibtoolArchives : Bool) : Set(String)
            shared = Set(String).new

            if ownedPaths.empty?
                return shared
            end

            fileList.each do |entry|
                if !installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                    next
                end

                destination, recorded = stagedInstallationPath(entry, stagedRoot, targetRoot)

                if !ownedPaths.includes?(recorded) || @replaceableInstalledSymlinks.includes?(recorded)
                    next
                end

                existing = File.info?(destination, follow_symlinks: false)

                if !existing
                    next
                end

                staged = File.info(entry, follow_symlinks: false)
                same = staged.directory? && existing.directory?

                if (staged.file? && existing.file?) || (staged.symlink? && existing.symlink?)
                    stagedRecord = Software::Information::InstalledFile.capture(path: recorded, installedPath: entry)
                    currentRecord = Software::Information::InstalledFile.capture(path: recorded, installedPath: destination)
                    same = !!stagedRecord && !!currentRecord && stagedRecord.checksum == currentRecord.checksum
                end

                if !same
                    owners = Ism.installedSoftwares.reject { |item| item.fullVersionName == @information.fullVersionName || item.fullVersionName == replacedName }

                    identities = owners.select { |item| item.installedFilePaths.includes?(recorded) }.map(&.fullVersionName)
                    raise IO::Error.new(Core::Interface.conflict(recorded, identities.join(", "), @information.fullVersionName))
                end

                shared.add(recorded)
            end

            return shared
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Track old library files and runtime links only after collision checks have succeeded.
        # Example: skip a development link such as libfoo.so when only the default SDK changes.
        private def rememberPreviousLibrary(path : String, recorded : String)
            if !CommandLine::Default::SharedLibraryPath.matches?(File.basename(recorded))
                return
            end

            if File.symlink?(path) && recorded.ends_with?(".so") && !Ism.libraryProviders.links.includes?(recorded)
                return
            end

            Ism.libraryRestarts.remember(path: path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Only the selected replacement and the current version can yield a runtime path.
        # Example: adding a parallel release keeps the previously installed owner protected.
        private def stageLibraryProviders(targetRoot : String, stagedRoot : String, fileList : Array(String),
                                          previousFiles, replaced : Software::Information?)
            retained = Ism.installedSoftwares.reject do |software|
                software.fullVersionName == @information.fullVersionName ||
                    (replaced && software.fullVersionName == replaced.fullVersionName)
            end

            Ism.loadLibraryDirectories(root: targetRoot)
            Ism.libraryProviders.stage(root: targetRoot, stagedRoot: stagedRoot, files: fileList,
                                       previous: previousFiles, retained: retained, requester: @information.fullVersionName)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Inspect the selected release and the incoming files after stripping.
        # Example: an additional Python version has no previous record to compare.
        private def compareInstalledLibraries(targetRoot : String, stagedRoot : String, previousFiles, fileList : Array(String),
                                              preserveLibtoolArchives : Bool)
            guard = Software::SecurityMetadata::MountGuard.new(root: targetRoot, reportSkippedMounts: false)
            installed = Array(String).new

            previousFiles.each_value do |file|
                if file.installationPass && file.installationPass != CommandLine::Default::FinalInstallationPass
                    next
                end

                path = Core::LibraryDependencies.resolveTargetFile(root: targetRoot, path: file.path, followFinalLink: false)

                if path && guard.allowsMetadata?(path: path)
                    installed << path
                end
            end

            incoming = fileList.select do |entry|
                installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
            end

            restarts = targetRoot == "/" ? Ism.libraryRestarts : nil

            missing = Core::LibraryDependencies.compareSonames(installed: installed, incoming: incoming, restarts: restarts)

            if missing.empty?
                return
            end

            recordRetiringLibraries(targetRoot: targetRoot, stagedRoot: stagedRoot, previousFiles: previousFiles,
                                    incoming: incoming, missing: missing)
        rescue exception : IO::Error
            # Without a complete comparison, leave old entries in place.
            Ism.retiringLibraries.clear
            Ism.libraryInspectionIncomplete = true
        end

        # Associate the old runtime links and their targets with the missing SONAME.
        # Example: keep both libdemo.so.1 and libdemo.so.1.2 until the last client migrates.
        private def recordRetiringLibraries(targetRoot : String, stagedRoot : String, previousFiles, incoming, missing)
            staged = incoming.map { |entry| entry.lchop(stagedRoot) }.to_set

            previousFiles.each_value do |file|
                if file.installationPass != CommandLine::Default::FinalInstallationPass || file.path.starts_with?("/etc/")
                    next
                end

                target = Core::LibraryDependencies.resolveTargetFile(root: targetRoot, path: file.path)
                identity = missing[target]?

                if !identity || !target
                    next
                end

                name = identity.first

                if staged.includes?(file.path)
                    # A development link such as libdemo.so may point to the new ABI.
                    # Never publish a different ABI over the old library or its runtime name.
                    if File.basename(file.path) == name || !File.symlink?(File.join(targetRoot, file.path.lchop('/')))
                        raise ArgumentError.new(CommandLine::Default::LibraryReplacementConflict % file.path)
                    end
                else
                    Ism.retiringLibraries[file.path] = name
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Loads paths from an earlier installation of this same version.
        # Example: reinstalling example-1.0 preserves the ownership of its existing binary.
        # A pending retry may already have a partial incoming record.
        private def previousInstalledFiles(replaced : Software::Information?)
            records = Hash(String, Software::Information::InstalledFile).new

            if replaced
                replaced.installedFiles.each do |file|
                    records[file.path] = file
                end
            end

            if File.exists?(@information.installedFilePath)
                previous = Software::Information.loadConfiguration(path: @information.installedFilePath)

                previous.installedFiles.each do |file|
                    records[file.path] = file
                end
            end

            return records
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Captures the final installed files after stripping and post-installation changes.
        # Example: if internal maintenance rewrites a file, the new contents are hashed.
        private def captureInstalledFiles(installedPaths : Hash(String, String)) : Array(Software::Information::InstalledFile)
            records = Array(Software::Information::InstalledFile).new

            installedPaths.each do |recordedPath, installedPath|
                if record = Software::Information::InstalledFile.capture(path: recordedPath, installedPath: installedPath)
                    records << record
                end
            end

            return records
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelSourcesArchitecturePath : String
            return "#{kernelSourcesPath}arch/"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelKconfigFilePath : String
            return "#{kernelSourcesPath}Kconfig"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelArchitectureKconfigFilePath : String
            return "#{kernelSourcesArchitecturePath}Kconfig"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelConfigFilePath : String
            return "#{kernelSourcesPath}.config"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelOptionsDatabasePath : String
            return "#{Ism.hostSettings.targetPath}#{ISM::Path::KernelOptionsDirectory}#{mainKernelName}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Refreshes the option database using the same source reader as the solver.
        # Example: USB_CAMERA records its full USB && (PCI || OF) expression.
        def updateKernelOptionsDatabase
            ISM::Core::Notification.updateKernelOptionsDatabase(Ism.selectedKernel(identityOnly: true))
            catalog = ISM::KernelOptionCatalog.new(root: kernelSourcesPath, architecture: Ism.kernelConfigurationArchitecture)

            # All options in this catalogue share the same destination.
            databasePath = kernelOptionsDatabasePath
            makeDirectoryNoChroot(path: databasePath)

            # Let the signal handler run even during a long sequence of local writes.
            writtenOptions = 0

            catalog.definitions.each_key do |name|
                if writtenOptions == Default::KernelOptionYieldInterval
                    Fiber.yield
                    writtenOptions = 0
                end

                option = ISM::KernelOption.new(name: name,
                                               description: catalog.description(name: name),
                                               tristate: catalog.modular?(name: name),
                                               dependencyExpression: catalog.promptConditions(name: name) || "")
                option.writeConfiguration(path: "#{databasePath}/#{name}.inf")
                writtenOptions += 1
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def recordNeededKernelOptions
            ISM::Core::Notification.recordNeededKernelOptions
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
        
        # Remove temporary tools only after the verified final transition.
        protected def cleanCrossToolchain
            if @removeCrossToolchain
                Ism.verifyBootstrapStage(stage: Publication::Default::Stages.last)
                Core::Notification.runningSubProcess(Core::Notification::Default::RemoveCrossToolchainText)
                Ism.removeCrossToolchain
                Ism.verifyBootstrapStage(stage: Publication::Default::Stages.last, finish: true)
                Ism.systemInformation.setCrossToolchainFullyBuilt(true)
                @removeCrossToolchain = false
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def releaseWorkspace
            ISM::Core::Notification.clean(@information)
            cleanCrossToolchain

            unless @analysisRoot
                removeAttempt
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def cleanWorkDirectoryPath
            if File.info?(hostWorkspacePath, follow_symlinks: false)
                raise IO::Error.new(Default::Refused)
            end

            createAttempt
        rescue failure
            ISM::Error.propagate(failure)
        end

        def option(name : String) : Bool
            return @information.option(name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dependency(fullName : String) : Software::Information
            (@information.buildDependencies + @information.installedChoiceDependencies).each do |entry|
                if entry.fullName == fullName
                    if version = @information.bootstrapReleases[fullName]?
                        return entry.information(resolvedVersion: version)
                    end

                    return entry.information
                end
            end

            return Software::Information.new

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def isGreatestVersion : Bool
            return Ism.softwareIsGreatestVersion(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def versionFamily : String
            @information.versionFamily
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def majorVersion : Int32
            return @information.version.split('.')[0]?.to_s.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def minorVersion : Int32
            return @information.version.split('.')[1]?.to_s.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def patchVersion : Int32
            return @information.version.split('.')[2]?.to_s.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyVersion(fullName : String) : String
            return dependency(fullName).version
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyMajorVersion(fullName : String) : Int32
            return dependency(fullName).version.split('.')[0]?.to_s.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyMinorVersion(fullName : String) : Int32
            return dependency(fullName).version.split('.')[1]?.to_s.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyPatchVersion(fullName : String) : Int32
            return dependency(fullName).version.split('.')[2]?.to_s.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def softwareVersion(fullName : String) : String
            if (@information.buildDependencies + @information.installedChoiceDependencies).any? { |entry| entry.fullName == fullName}
                return dependencyVersion(fullName)
            else
                return Ism.getSoftwareInformation(fullName).version
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwareMajorVersion(fullName : String) : Int32
            if (@information.buildDependencies + @information.installedChoiceDependencies).any? { |entry| entry.fullName == fullName}
                return dependencyMajorVersion(fullName)
            else
                return Ism.getSoftwareInformation(fullName).version.split('.')[0]?.to_s.to_i
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwareMinorVersion(fullName : String) : Int32
            if (@information.buildDependencies + @information.installedChoiceDependencies).any? { |entry| entry.fullName == fullName}
                return dependencyMinorVersion(fullName)
            else
                return Ism.getSoftwareInformation(fullName).version.split('.')[1]?.to_s.to_i
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwarePatchVersion(fullName : String) : Int32
            if (@information.buildDependencies + @information.installedChoiceDependencies).any? { |entry| entry.fullName == fullName}
                return dependencyPatchVersion(fullName)
            else
                return Ism.getSoftwareInformation(fullName).version.split('.')[2]?.to_s.to_i
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwareIsInstalled(softwareName : String) : Bool
            return Ism.softwareAnyVersionInstalled(softwareName)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def architecture(architecture : String) : Bool
            return Ism.hostSettings.architecture == architecture
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelSelected : Bool
            return kernelIsSelected
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def component(name : String) : String
            key = "Component:#{name}"
            Ism.registry.validate(key)
            selected = Ism.registry.choices(key)

            unless selected.size == 1
                raise ArgumentError.new("Expected one provider for #{name}")
            end
            selected.first.split(':').last
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
