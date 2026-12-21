module ISM

    class CommandLine

        # Require the API by its real path so Crystal preserves its file and line numbers.
        # Example: a failure in Software.cr keeps that filename in the task backtrace.
        private def getRequiredLibraries(taskDirectory : String) : String
            requireFileContent = File.read_lines("/#{Path::LibraryDirectory}#{Filename::RequiredLibraries}")
            requiredLibraries = String::Builder.new

            requireFileContent.each do |line|
                if line == "# Command-line commands"
                    break
                end

                if line.includes?("require \".")
                    library = line.split('"')[1]
                    absolutePath = ::Path.new("/", Path::LibraryDirectory, library).normalize
                    relativePath = absolutePath.relative_to(::Path.new(taskDirectory))
                    requiredLibraries << "require #{("./#{relativePath.to_s}").inspect}\n"
                else
                    requiredLibraries << line << '\n'
                end
            end

            return requiredLibraries.to_s

            rescue exception
                ISM::Error.report(exception)
        end

        private def getRequestedSoftwareFullVersionNames
            names = @requestedSoftwares.map { |software| software.fullVersionName.inspect }

            if names.empty?
                return "requestedSoftwareFullVersionNames = Array(String).new"
            end
            return "requestedSoftwareFullVersionNames = Array(String){#{names.join(", ")}}"

            rescue exception
                ISM::Error.report(exception)
        end

        private def getRequiredTargets(declarative : Set(Int32), neededSoftwares : Array(Software::Information), sourceMap : Core::TaskSourceMap, firstLine : Int32) : String
            requiredTargetArrayResult = String::Builder.new
            requiredTargetArrayResult << "targets = ISM::Error.startup { ["
            requiredTargetOptionsResult = String::Builder.new
            requiredTargetOptionsResult << "\n"
            targetLines = Array(String).new

            additionalInformationNumber = 0
            indexResult = String::Builder.new
            indexResult << "targetsAdditionalInformationIndex = ["

            neededSoftwares.each_with_index do |software, index|
                if software.declarative?
                    declarative << index
                end
                constructor = declarative.includes?(index) ? "ISM::VirtualSoftware" : "Target#{index}"

                unless index.zero?
                    requiredTargetArrayResult << ",\n"
                end
                requiredTargetArrayResult << "#{constructor}.new(#{software.filePath.inspect})"
                if index == neededSoftwares.size - 1
                    requiredTargetArrayResult << "] }"
                end

                software.providerSelections.each do |key, version|
                    requiredTargetOptionsResult << "targets[#{index}].information.providerSelections[#{key.inspect}] = #{version.inspect}\n"
                end
                requiredTargetOptionsResult << "targets[#{index}].information.providerFingerprint = #{software.providerFingerprint.inspect}\n"

                #GENERATE TARGET OPTION ARRAY
                software.options.each do |option|
                    if option.active
                        requiredTargetOptionsResult << "targets[#{index}].information.enableOption(#{option.name.inspect})\n"
                    else
                        requiredTargetOptionsResult << "targets[#{index}].information.disableOption(#{option.name.inspect})\n"
                    end
                end

                if !software.selectedDependencies.empty?
                    selections = software.selectedDependencies.map { |name| name.inspect }.join(", ")
                    requiredTargetOptionsResult << "targets[#{index}].information.selectedDependencies = [#{selections}]\n"
                end

                # Record the exact interval before adding the next installer.
                if declarative.includes?(index)
                    next
                end
                fileContent = File.read_lines(software.requireFilePath)

                Core::InstallerChecksums.calculate(fileContent).each do |name, digest|
                    requiredTargetOptionsResult << "targets[#{index}].installerChecksums[#{name.inspect}] = #{digest.inspect}\n"
                end
                sourceMap.appendInstaller(software: software, lines: fileContent, index: index,
                                          firstLine: firstLine + targetLines.size, output: targetLines)

                fileContent.each do |line|
                    #GENERATE ADDITIONAL INFORMATION INDEX ARRAY
                    if line.includes?("def showInformations")

                        if additionalInformationNumber >= 1
                            indexResult << ",\n"
                        end

                        if additionalInformationNumber == 0
                            indexResult << "\t#{index}"
                        elsif index != neededSoftwares.size-1
                            indexResult << "\t\t\t#{index}"
                        else
                            indexResult << "\t\t\t#{index}"
                        end

                        additionalInformationNumber += 1
                    end

                end

                targetLines << String.new
            end

            indexResult << "]\n"

            return String.build do |output|
                targetLines.join(output, "\n")
                output << '\n' << requiredTargetArrayResult.to_s << requiredTargetOptionsResult.to_s

                if additionalInformationNumber == 0
                    output << "targetsAdditionalInformationIndex = Array(Int32).new\n"
                else
                    output << indexResult.to_s
                end
            end

            rescue exception
                ISM::Error.report(exception)
        end

        # Quote both names as Crystal literals for the generated installer.
        private def versionReplacementInstructions : String
            return @versionReplacements.map do |target, previous|
                "Ism.versionReplacements[#{target.inspect}] = #{previous.inspect}"
            end.join("\n")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Send only changed version decisions and verified patch identities to the generated task.
        private def securityInstructions : String
            lines = Array(String).new

            @securityVersions.each do |key, version|
                options = key[2].map { |name| name.inspect }.join(", ")
                selection = options.empty? ? "Array(String).new" : "Array(String){#{options}}"
                lines << "Ism.securityVersions[{#{key[0].inspect}, #{key[1].inspect}, #{selection}}] = #{version.inspect}"
            end

            lines << "securityPatches = Hash(String, Array(ISM::PatchInformation::Applied)).new"
            review = @securityAssessment

            if review
                review.expected.each do |name, records|
                    entries = records.map do |record|
                        "ISM::PatchInformation::Applied.new(#{record.id.inspect}, #{record.checksum.inspect}, false, #{record.stripLevel})"
                    end
                    lines << "securityPatches[#{name.inspect}] = [#{entries.join(", ")}]"
                end
            end

            return lines.join("\n")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Cleanup runs on the machine hosting ISM, even when the target is a separate root.
        def verifyTaskCleanup(plan : Array(Software::Information))
            if !plan.empty? && plan.all?(&.declarative?)
                return
            end
            if Core::TaskWorkspace.cleanupUtility?
                return
            end
            Core::Notification.error("ISM needs setpriv to clean up the build directory safely.", nil,
                title: "Installation cannot start", action: "Rebuild Util-Linux with setpriv enabled on the system running ISM.")
            exitProgram(code: Core::ExitCode::InstallationFailure)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def startInstallationProcess(neededSoftwares : Array(Software::Information), addFavourites : Bool = false, withoutCheckpoint : Bool = false)
            @registry.reboot
            if !neededSoftwares.empty? && neededSoftwares.all?(&.declarative?)
                neededSoftwares.each_with_index do |software, index|
                    verifyAllowed(software: software)
                    software.notifyRegistration(index, neededSoftwares.size)
                    beginSoftwareInstallation(software)
                    registerSoftware(software)
                    if previous = replacedVersion(software: software)
                        finishVersionReplacement(software, previous)
                    end
                    completeRegistration(software, addFavourites)
                end
                if @settings.autoBuildKernel && kernelIsSelected
                    rebuildKernelForInstalledRequirements
                end
                return
            end
            freshBuilds = withoutCheckpoint ? @requestedSoftwares.map { |request| {request.fullVersionName, request.getEnabledPass} } : Array(Tuple(String, String)).new
            apiDigest = Digest::SHA512.new

            Dir.glob(File.join("/", Path::LibraryDirectory, "ISM/**/*.cr")).sort.each do |path|
                apiDigest.update(File.read(path))
            end
            outputToken = Random::Secure.hex(16)
            verifyTaskCleanup(neededSoftwares)
            Core::Security.restrictInstallation
            workspace = Core::TaskWorkspace.create

            @taskCleanup = ->do
                workspace.close
                nil
            end
            taskDirectory = workspace.directory
            sourceMap = Core::TaskSourceMap.new(directory: taskDirectory)
            header = <<-CODE
                    #LOADING LIBRARIES
                    #{getRequiredLibraries(taskDirectory: taskDirectory)}

                    # Start ordinary task work with the service account's credentials.
                    ISM::Core::Security.dropToIsm
                    manager = ISM::Core::TaskChannel.connect

                    # The task sends its output through a pipe to the invoking terminal.
                    Colorize.enabled = #{Colorize.enabled?}
                    ISM::Core::Terminal.forwardedProgress = #{Core::Terminal.supportsAnimation}
                    STDOUT.sync = true
                    ISM::Core::InstallationOutput.taskToken = "#{outputToken}"

                    # Report uncaught task failures outside the individual installation steps.
                    at_exit do |status, failure|
                        if failure
                            ISM::Core::InstallationOutput.signalTaskNotification(event: "stage-failure")
                            ISM::Core::InstallationOutput.sendTaskTrace(frames: failure.backtrace, reason: failure.message.to_s)
                            # Crystal writes its original report after this hook. Keep it in the log through EOF.
                        end
                    end

                    #LOADING REQUESTED SOFTWARE VERSION NAMES
                    #{getRequestedSoftwareFullVersionNames}

                    #LOADING TARGETS, ADDITIONAL INFORMATION INDEX AND NEEDED OPTIONS
                    CODE

            declarative = Set(Int32).new
            targets = getRequiredTargets(declarative, neededSoftwares: neededSoftwares, sourceMap: sourceMap, firstLine: header.count('\n') + 2)
            body = <<-CODE

                    #LOADING DATABASE
                    Ism = ISM::Error.startup { ISM::CommandLine.new(options: Array(ISM::CommandLine::Option).new) }
                    Ism.installationManager = manager
                    at_exit { ISM::Core::Security.restoreSystemAccess(commandLine: Ism) }
                    Ism.installEmergencyCleanup
                    Ism.loadSettingsFiles
                    Ism.planningSoftware = true
                    Ism.loadBaseDirectories
                    Ism.loadPortsDatabase
                    Ism.loadSoftwareDatabase
                    Ism.loadInstalledSoftwareDatabase
                    Ism.loadPendingSoftwareInstallations
                    Ism.requestedSoftwares = requestedSoftwareFullVersionNames.map { |entry| Ism.getSoftwareInformation(entry)}
                    #{versionReplacementInstructions}
                    #{securityInstructions}
                    Ism.softwarePlannedForInstallation = targets.map do |targetSoftware|
                        targetSoftware.information
                    end

                    freshBuilds = Array(Tuple(String, String)).new#{freshBuilds.map { |entry| " << #{entry.inspect}" }.join}
                    declarativeItems = Set(Int32).new#{declarative.map { |item| " << #{item}" }.join}
                    limit = targets.size
                    installationStarted = Time.local
                    installationClock = Time.instant
                    installationResults = Array(ISM::Core::Notification::InstallationResult).new

                    targets.each_with_index do |target, index|
                        Ism.loadSystemInformationFile

                        information = target.information
                        Ism.verifyAllowed(software: information)
                        requiredPatches = securityPatches[information.patchSelectionKey]?
                        port = information.port
                        name = information.name
                        version = information.version
                        passNumber = information.getEnabledPassNumber
                        fullVersionName = information.fullVersionName
                        colouredFullVersionName = \"#\{information.fullName.colorize(ISM::Core::Colour::Default::Magenta)} /#\{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/\"

                        #START INSTALLATION PROCESS

                        ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "software")
                        if declarativeItems.includes?(index)
                            information.notifyRegistration(index, limit)
                            manager.request(ISM::Core::TaskChannel::Operation::BeginInstallation)
                            Ism.notePendingInstallation(information)
                            manager.request(ISM::Core::TaskChannel::Operation::RegisterSoftware)
                            Ism.installedSoftwares.reject! { |entry| entry.fullVersionName == fullVersionName }
                            Ism.installedSoftwares << information
                            Ism.finishSoftwareInstallation(software: information)
                            installationResults << ISM::Core::Notification::InstallationResult.new(name: name, version: version, buildTime: 0.seconds)
                            next
                        end
                        Ism.updateInstallationTerminalTitle(index, limit, port, name, version, passNumber)
                        ISM::Core::Notification.softwareInstallationStarted(index, limit, port, name, version, passNumber)

                        manager.request(ISM::Core::TaskChannel::Operation::Prepare)

                        checkpoint = ISM::Software::InstallationCheckpoint::Session.new(target, "#{apiDigest.hexfinal}")
                        bypass = freshBuilds.includes?({fullVersionName, information.getEnabledPass})
                        resumed = checkpoint.resume(force: bypass)
                        if resumed
                            target.check
                            if requiredPatches
                                ISM::Core::Security::Assessment.verifyApplied(software: information, required: requiredPatches)
                            end
                        else
                            checkpoint.start
                            #Setup
                            begin
                                target.setup
                            rescue exception
                                ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                functionName: "setup",
                                                errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"setup".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                exception: exception)
                            end

                            checkpoint.advance("setup", "download")
                            begin
                                target.download
                            rescue exception
                                ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                functionName: "download",
                                                errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"download".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                exception: exception)
                            end

                            checkpoint.advance("download", "check")
                            begin
                                target.check
                            rescue exception
                                ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                functionName: "check",
                                                errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"check".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                exception: exception)
                            end

                            checkpoint.advance("check", "extract")
                            begin
                                target.extract
                            rescue exception
                                ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                functionName: "extract",
                                                errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"extract".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                exception: exception)
                            end

                            checkpoint.advance("extract", "patch")
                            begin
                                if requiredPatches
                                    information.appliedPatches.clear
                                end
                                target.patch
                                if requiredPatches
                                    ISM::Core::Security::Assessment.verifyApplied(software: information, required: requiredPatches)
                                end
                            rescue exception
                                ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                functionName: "patch",
                                                errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"patch".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                exception: exception)
                            end

                        end

                        Ism.beginBuildEnvironment(software: information)
                        begin
                            buildTime = checkpoint.duration
                            unless resumed
                                checkpoint.advance("patch", "prepare")
                                begin
                                    target.prepare
                                rescue exception
                                    ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                    functionName: "prepare",
                                                    errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                    error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"prepare".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                    exception: exception)
                                end

                                checkpoint.advance("prepare", "configure")
                                begin
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "stage-output")

                                    target.configure
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "end-stage-output")
                                rescue exception
                                    ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                    functionName: "configure",
                                                    errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                    error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"configure".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                    exception: exception)
                                end

                                buildClock = Time.instant

                                checkpoint.advance("configure", "build")
                                begin
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "stage-output")

                                    target.build
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "end-stage-output")
                                rescue exception
                                    ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                    functionName: "build",
                                                    errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                    error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"build".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                    exception: exception)
                                end

                                buildTime = Time.instant - buildClock
                                checkpoint.save(buildTime)
                            end

                            begin
                                target.prepareInstallation
                            rescue exception
                                ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                                functionName: "prepareInstallation",
                                                errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                                error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"prepareInstallation".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                                exception: exception)
                            end
                        ensure
                            Ism.endBuildEnvironment
                        end

                        begin
                            directoryNumber, symlinkNumber, fileNumber, totalSize = target.recordInstallationInformation
                            Ism.recordInstallationDetails(directoryNumber, symlinkNumber, fileNumber, totalSize)
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "recordInstallationInformation",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"recordInstallationInformation".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "stage-output")

                            checkpoint.discard
                            manager.request(ISM::Core::TaskChannel::Operation::BeginInstallation)
                            Ism.notePendingInstallation(information)
                            target.install
                            ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "end-stage-output")
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "install",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"install".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            target.recordNeededKernelOptions
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "recordNeededKernelOptions",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"recordNeededKernelOptions".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            target.clean
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "clean",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"clean".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        # addInstalledSoftware already published the independent installed record.
                        unless Ism.installedSoftwares.any? { |item| item.fullVersionName == information.fullVersionName }
                            Ism.installedSoftwares << information
                        end

                        manager.request(ISM::Core::TaskChannel::Operation::Clean)
                        Ism.finishSoftwareInstallation(software: information)

                        ISM::Core::Notification.softwareInstallationCompleted(index, limit, port, name, version, passNumber)

                        installationResults << ISM::Core::Notification::InstallationResult.new(name: name, version: version, buildTime: buildTime)

                    end

                    ISM::Core::InstallationOutput.signalTaskNotification(event: "packages-complete")
                    manager.request(ISM::Core::TaskChannel::Operation::CheckKernel)
                    manager.close
                    libraryReport = Ism.verifyInstalledLibraries

                    targetsAdditionalInformationIndex.each do |index|
                        targets[index].showInformations
                    end

                    restartReport = Ism.libraryRestarts.report(root: File.realpath(Ism.settings.rootPath))
                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "report")
                    ISM::Core::Notification.installationDetails(
                        results: installationResults,
                        startedAt: installationStarted,
                        finishedAt: Time.local,
                        elapsed: Time.instant - installationClock,
                        directoryNumber: Ism.totalInstalledDirectoryNumber,
                        symlinkNumber: Ism.totalInstalledSymlinkNumber,
                        fileNumber: Ism.totalInstalledFileNumber,
                        totalSize: Ism.totalInstalledSize,
                        logPath: File.join(Ism.settings.rootPath, ISM::Path::LogsDirectory),
                        libraryReport: libraryReport,
                        restartReport: restartReport
                    )

                    CODE

            tasks = "#{header}\n#{targets}#{body}"
            sourceMap.taskLines = tasks.lines
            workspace.writeSource(tasks)

            buildTasksFile(workspace, sourceMap: sourceMap)

            runTasksFile(workspace, declarative, addFavourites: addFavourites, softwareList: neededSoftwares, outputToken: outputToken, sourceMap: sourceMap)

            rescue exception
                ISM::Error.report(exception)
            ensure
                @taskCleanup.try(&.call)
                @taskCleanup = nil
        end

        private def buildTasksFile(workspace : Core::TaskWorkspace, sourceMap : Core::TaskSourceMap)
            puts
            status, diagnostics = compileTask(workspace)

            # Crystal also writes warnings to stderr. The exit status decides if the build failed.
            if !status.success?
                sourceMap.reportCompilation(diagnostics: diagnostics, logDirectory: File.join(@settings.rootPath, Path::LogsDirectory))
                exitProgram(code: ISM::Core::ExitCode::TaskCompilationFailure)
            end

            if !diagnostics.empty?
                Core::Notification.compilerDiagnostics(diagnostics: diagnostics)
            end

            rescue exception
                ISM::Error.report(exception)
        end

        # Start before spawning so an interrupt during process creation is covered.
        private def superviseInstallation(enabled : Bool)
            Core::InstallationChildren.supervise(enabled: enabled)
            @supervisingInstallation = enabled
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Compiles the task while refreshing the terminal line until Crystal exits.
        # Example: the first frame appears immediately, even for a short build.
        private def compileTask(workspace : Core::TaskWorkspace) : Tuple(Process::Status, String)
            success = false

            begin
                Core::Notification.taskCompilationProgress(frame: 0)
                compilerOutput = IO::Memory.new
                superviseInstallation(enabled: true)
                environment = workspace.environment
                environment["HOME"] = workspace.build
                environment["CRYSTAL_CACHE_DIR"] = workspace.compilerCache
                environment["CRYSTAL_WORKERS"] = @settings.makeOptions[2..-1]
                mask = LibC.umask(0o077)

                begin
                    compiler = Process.new(command: Core::TaskWorkspace::Default::Compiler,
                                           args: ["build", workspace.source, "--no-color", "--error-trace", "-o", workspace.output],
                                           env: environment, clear_env: true, error: compilerOutput, chdir: workspace.directory)
                ensure
                    LibC.umask(mask)
                end
                frame = 1

                until compiler.terminated?
                    sleep(50.milliseconds)

                    if !compiler.terminated?
                        Core::Notification.taskCompilationProgress(frame: frame)
                        frame += 1
                    end
                end

                status = compiler.wait
                success = status.success?
                return {status, compilerOutput.to_s}
            ensure
                if @supervisingInstallation && !success
                    Core::InstallationChildren.stop
                end
                superviseInstallation(enabled: false)
                Core::Notification.taskCompilationResult(success: success)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def runTasksFile(workspace : Core::TaskWorkspace, declarative : Set(Int32), addFavourites : Bool, softwareList : Array(Software::Information), outputToken : String, sourceMap : Core::TaskSourceMap)
            digest = workspace.publish

            logPaths = softwareList.map do |software|
                directory = File.join(@settings.rootPath, Path::LogsDirectory, software.port)
                createSystemDirectory(directory)
                File.join(directory, installationLogFilename(software: software))
            end

            process = streamInstallationTask(workspace, declarative, digest, addFavourites, softwareList: softwareList, logPaths: logPaths, outputToken: outputToken, sourceMap: sourceMap)

            if !process.success?
                exitProgram(code: ISM::Core::ExitCode.taskFailure(status: process))
            end

            rescue exception
                ISM::Error.report(exception)
        end

        # Keeps separate logs for each installation pass of the same software version.
        # Example: Binutils-2.45.0-Pass1.log survives when Pass2 starts.
        private def installationLogFilename(software : Software::Information) : String
            passNumber = software.getEnabledPassNumber

            if passNumber > 0
                return "#{software.versionName}-Pass#{passNumber}.log"
            end

            return "#{software.versionName}.log"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        module InstallationReminder
            Title = " Warning: Local changes may affect this build "
            Variables = "Build environment"
            Additional = "Additional dependencies"
            Excluded = "Excluded dependencies"
            Selections = "Locally selected dependencies"
            Restricted = "Provider selected due to blacklist"
            Patches = "Applied local patches"
            Hidden = "(value hidden)"
            SafeFlags = /\A(?:-(?:O[0-3sg]|pipe|march=native|g|flto|fPIC|Wall)(?: +|$))+\z/
            SafePython = /\A\/usr\/(?:lib(?:64)?\/python\/[0-9.]+\/)?bin\/python[0-9.]*\z/
        end

        # Only disclose familiar flags and interpreter paths. Arbitrary variables may contain secrets.
        private def installationReminder(software : Software::Information, patches : Array(String)) : String
            variables = buildOverrides(software)
            flags = effectiveBuildOptions

            if flags != Settings::Default::BuildOptions
                Core::Environment::Default::Flags.each { |name| variables[name] ||= flags }
            end

            sections = Hash(String, Array(String)).new

            sections[InstallationReminder::Variables] = variables.keys.sort.map do |name|
                value = variables[name]
                safe = ({"CFLAGS", "CXXFLAGS"}.includes?(name) && InstallationReminder::SafeFlags.matches?(value)) ||
                       (name == "PYTHON" && InstallationReminder::SafePython.matches?(value))
                shown = safe ? value : InstallationReminder::Hidden
                "#{name.colorize(Core::Colour::Default::Purple)}  #{shown.colorize(Core::Colour::Default::White)}"
            end
            unless software.passEnabled
                sections[InstallationReminder::Additional] = localRequirements(software)
                sections[InstallationReminder::Excluded] = excludedRequirements(software)
            end
            selected = preferences(software).selectedDependencies | preferences(software, software.version).selectedDependencies
            sections[InstallationReminder::Selections] = software.selectedDependencies & selected

            if restricted = @blacklistSelections[software.fullVersionName]?
                sections[InstallationReminder::Restricted] = software.selectedDependencies & restricted.to_a
            end
            sections[InstallationReminder::Patches] = patches

            if sections.values.all?(&.empty?)
                return ""
            end

            String.build do |output|
                output.puts InstallationReminder::Title.colorize(Core::Colour::Default::WarningForeground).back(Core::Colour::Default::WarningBackground)
                output.puts
                sections.each do |label, entries|
                    if entries.empty?
                        next
                    end
                    output.puts "    #{label.colorize(Core::Colour::Default::Green)}"
                    entries.each do |entry|
                        if label == InstallationReminder::Variables
                            output.puts "        #{entry}"
                        else
                            clean = entry.gsub(/[[:cntrl:]]/, "")

                            if match = /\A(@[^:]+):([A-Za-z0-9.+_-]+)(.*)\z/.match(clean)
                                clean = "#{match[1].colorize(Core::Colour::Default::PortName)}:#{match[2].colorize(Core::Colour::Default::Green)}#{Core::Notification.colourVersionComparisons(match[3], Core::Colour::Default::SoftwareVersion)}"
                            end
                            output.puts "        #{clean}"
                        end
                    end
                end
                output.puts
            end
        rescue
            # Reporting must never replace the original task failure.
            ""
        end

        # Neither the destination nor the identity of the package comes from the worker.
        # Keep the original declarations until the manager commits the new record.
        @retiringResources = Hash(String, Software::Information).new

        private def prepareResources(software, metadataOnly : Bool)
            if software.passEnabled
                return
            end
            previous = replacedVersion(software) || @installedSoftwares.find { |item| item.fullVersionName == software.fullVersionName }

            unless previous
                return
            end
            if metadataOnly && !previous.installedFiles.empty?
                raise IO::Error.new("Cannot replace installed files with a metadata-only recipe for #{software.fullVersionName}")
            end
            if previous.resources.reject("PORTCOMMIT").empty? || previous.resources.reject("PORTCOMMIT") == software.resources.reject("PORTCOMMIT")
                return
            end
            remaining = @installedSoftwares.reject { |item| item.fullVersionName == previous.fullVersionName }
            ShellRegistry.remove(previous, remaining + [software], preview: true)
            @retiringResources[software.fullVersionName] = previous
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def registerSoftware(software)
            if @securityAssessment.try(&.expected[software.patchSelectionKey]?).try { |patches| !patches.empty? }
                raise IO::Error.new("A metadata-only package cannot apply security patches")
            end
            prepareResources(software, metadataOnly: true)
            software.builtAdditionalDependencies = localRequirements(software).sort
            software.builtExcludedDependencies = excludedRequirements(software)
            applyResources(software)
            addInstalledSoftware(software)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def applyResources(software)
            if software.passEnabled || software.accounts.empty?
                return
            end
            ShellRegistry.validateAccounts(software)
            software.accounts.each { |account| account.install(software) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def completeRegistration(software, addFavourites)
            identity = software.fullVersionName

            updateInstalledRecords do
                marker = pendingSoftwareInstallationPath(identity)

                unless File.info(marker, follow_symlinks: false).file? && File.read_lines(marker).first? == identity &&
                       File.info(software.installedFilePath, follow_symlinks: false).file?
                    raise IO::Error.new("Invalid installation records for #{identity}")
                end
                record = loadInstalledSoftware(software.port, software.name, software.version)

                if record.fullVersionName != identity || record.resources.reject("PORTCOMMIT") != software.resources.reject("PORTCOMMIT")
                    raise IO::Error.new("Incomplete installation of #{identity}")
                end
                if previous = @retiringResources.delete(identity)
                    others = @installedSoftwares.reject { |item| item.fullVersionName == previous.fullVersionName }
                    retireResources(previous, others + [record])
                end
                replaced = @versionReplacements[identity]?
                @installedSoftwares.reject! { |old| old.fullVersionName == identity || (!software.passEnabled && old.fullVersionName == replaced) }
                @installedSoftwares << record
                favourite = addFavourites && @requestedSoftwares.any? { |item| item.fullVersionName == identity }

                if commitInstallation(software, favourite)
                    loadFavouriteGroupsDatabase
                    recoverFavourites
                end
                if replaced && !software.passEnabled && !software.isKernelSources
                    @registry.reboot(software)
                end
                if !software.passEnabled && software.isKernelSources && !@registry.labels(software).empty?
                    if !kernelIsSelected || selectedKernel(identityOnly: true).fullName != software.fullName
                        KernelSettings.save(record)
                    end
                end
                forgetPendingInstallation(software)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def serveInstallation(channel : Core::TaskChannel, declarative : Set(Int32), plan : Array(Software::Information), addFavourites : Bool)
            kernelItems = Set(Int32).new
            plan.each_with_index { |item, index| 
                if item.type == "KernelSoftware"
                    kernelItems << index
                end
             }
            offlinePasses = Set(Int32).new

            if File.realpath(@settings.rootPath) != "/"
                plan.each_with_index { |item, index| 
                    if item.passEnabled
                        offlinePasses << index
                    end
                 }
            end
            channel.serve(plan.size, kernelItems, declarative, offlinePasses) do |operation, index|
                software = plan[index]
                identity = software.fullVersionName

                case operation
                when .prepare?, .clean?
                    path = File.join(@settings.rootPath, Path::BuiltSoftwaresDirectory, software.port, software.name)
                    cleanBuildingDirectory(path)
                when .begin_installation?
                    beginSoftwareInstallation(software)
                when .register_software?
                    registerSoftware(software)
                when .open_publication?
                    unless File.info(pendingSoftwareInstallationPath(identity), follow_symlinks: false).file?
                        raise IO::Error.new("Missing installation marker for #{identity}")
                    end
                    prepareResources(software, metadataOnly: false)
                    applyResources(software)
                    if targetSystemInformation.handleChroot
                        Core::Security.unlockSystemAccess(self)
                    end
                when .register_installed_shells?
                    ShellRegistry.registerInstalledPasses(completedInstalledSoftwares)
                when .close_publication?
                    if (!software.shells.empty? || !software.loginDenialPrograms.empty?) &&
                       (!software.passEnabled || @settings.rootPath == "/" || targetSystemInformation.handleChroot)
                        record = loadInstalledSoftware(software.port, software.name, software.version)

                        unless record.fullVersionName == identity && record.resources.reject("PORTCOMMIT") == software.resources.reject("PORTCOMMIT")
                            raise IO::Error.new("Mismatched provider record")
                        end
                        ShellRegistry.publish(record)
                    end
                    if systemAccessNeedsRestore || targetSystemInformation.handleChroot
                        Core::Security.lockSystemAccess(self)
                    end
                when .complete?
                    completeRegistration(software, addFavourites)
                when .install_kernel?
                    if @settings.autoBuildKernel && kernelIsSelected
                        @installationDisplay.try { |display| display.managerOperation = true }
                        loadSystemInformationFile
                        @installedSoftwares.clear
                        loadInstalledSoftwareDatabase
                        loadNeededKernelOptions
                        generateKernelConfiguration
                        cleanKernelSources
                        buildKernel
                        installKernel
                        @installationDisplay.try { |display| display.managerOperation = false }
                    end
                when .check_kernel?
                    @installationDisplay.try { |display| display.managerOperation = true }
                    loadSystemInformationFile
                    if @settings.autoBuildKernel && kernelIsSelected
                        @installedSoftwares.clear
                        loadInstalledSoftwareDatabase
                        loadPendingSoftwareInstallations
                        rebuildKernelForInstalledRequirements
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def streamInstallationTask(workspace : Core::TaskWorkspace, declarative : Set(Int32), digest : String, addFavourites : Bool, softwareList : Array(Software::Information), logPaths : Array(String), outputToken : String, sourceMap : Core::TaskSourceMap) : Process::Status
            display = Core::InstallationOutput.new(token: outputToken, logPaths: logPaths, traceReport: ->sourceMap.runtimeReport(Array(String), String, Bool))
            success = false
            display.failureReminder = ->(index : Int32, patches : Array(String)) {
                installationReminder(softwareList[index], patches)
            }
            @installationDisplay = display
            superviseInstallation(enabled: true)
            begin
                reader, writer = IO.pipe(write_blocking: true)

                begin
                    status = UNIXSocket.pair do |parent, child|
                        channel = Core::TaskChannel.new(parent)
                        process = workspace.launch(digest, writer, child)
                        writer.close
                        result = Channel(Exception?).new(1)

                        spawn do
                            begin
                                serveInstallation(channel, declarative, softwareList, addFavourites)
                                result.send(nil)
                            rescue error
                                result.send(error)
                            end
                        end
                        begin
                            display.readTask(input: reader, replies: process.input)
                            outcome = process.wait
                        ensure
                            channel.close
                            fault = result.receive
                        end
                        Core::Security.restoreSystemAccess(self)
                        if fault && (outcome.success? || !fault.is_a?(IO::EOFError))
                            raise fault
                        end
                        outcome
                    end
                ensure
                    writer.close
                    reader.close
                end
                success = status.success?
                return status
            ensure
                begin
                    if !success
                        Core::InstallationChildren.stop
                    end
                ensure
                    @installationDisplay = nil
                    superviseInstallation(enabled: false)
                    display.finish(success: success)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
