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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequiredLibraries",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def getRequestedSoftwareFullVersionNames
            names = @requestedSoftwares.map { |software| software.fullVersionName.inspect }
            return "requestedSoftwareFullVersionNames = Array(String){#{names.join(", ")}}"

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequestedSoftwareFullVersionNames",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def getRequiredTargets(neededSoftwares : Array(Software::Information), sourceMap : Core::TaskSourceMap, firstLine : Int32) : String
            requiredTargetArrayResult = String::Builder.new
            requiredTargetArrayResult << "targets = ["
            requiredTargetOptionsResult = String::Builder.new
            requiredTargetOptionsResult << "\n"
            targetLines = Array(String).new

            additionalInformationNumber = 0
            indexResult = String::Builder.new
            indexResult << "targetsAdditionalInformationIndex = ["

            neededSoftwares.each_with_index do |software, index|
                #GENERATE TARGET ARRAY
                if neededSoftwares.size == 1
                    requiredTargetArrayResult << "Target#{index}.new(\"#{software.filePath}\")]"
                else
                    if index == 0
                        requiredTargetArrayResult << "\tTarget#{index}.new(\"#{software.filePath}\"),\n"
                    elsif index != neededSoftwares.size-1
                        requiredTargetArrayResult << "\t\t\tTarget#{index}.new(\"#{software.filePath}\"),\n"
                    else
                        requiredTargetArrayResult << "\t\t\tTarget#{index}.new(\"#{software.filePath}\")]\n"
                    end
                end

                software.providerSelections.each do |key, version|
                    requiredTargetOptionsResult << "targets[#{index}].information.providerSelections[#{key.inspect}] = #{version.inspect}\n"
                end
                requiredTargetOptionsResult << "targets[#{index}].information.providerFingerprint = #{software.providerFingerprint.inspect}\n"

                #GENERATE TARGET OPTION ARRAY
                software.options.each do |option|
                    if option.active
                        requiredTargetOptionsResult << "targets[#{index}].information.enableOption(\"#{option.name}\")\n"
                    else
                        requiredTargetOptionsResult << "targets[#{index}].information.disableOption(\"#{option.name}\")\n"
                    end
                end

                if !software.selectedDependencies.empty?
                    selections = software.selectedDependencies.map { |name| name.inspect }.join(", ")
                    requiredTargetOptionsResult << "targets[#{index}].information.selectedDependencies = [#{selections}]\n"
                end

                # Record the exact interval before adding the next installer.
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequiredTargets",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Quote both names as Crystal literals for the generated installer.
        private def versionReplacementInstructions : String
            return @versionReplacements.map do |target, previous|
                "Ism.versionReplacements[#{target.inspect}] = #{previous.inspect}"
            end.join("\n")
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
        end

        def startInstallationProcess(neededSoftwares : Array(Software::Information), addFavourites : Bool = false, withoutCheckpoint : Bool = false)
            freshBuilds = withoutCheckpoint ? @requestedSoftwares.map { |request| {request.fullVersionName, request.getEnabledPass} } : Array(Tuple(String, String)).new
            apiDigest = Digest::SHA512.new
            Dir.glob(File.join("/", Path::LibraryDirectory, "ISM/**/*.cr")).sort.each do |path|
                apiDigest.update(File.read(path))
            end
            outputToken = Random::Secure.hex(16)
            taskDirectory = File.expand_path(File.join(@settings.rootPath, Path::RuntimeDataDirectory))
            Dir.mkdir_p(taskDirectory)
            taskDirectory = File.realpath(taskDirectory)
            sourceMap = Core::TaskSourceMap.new(directory: taskDirectory)
            header = <<-CODE
                    #LOADING LIBRARIES
                    #{getRequiredLibraries(taskDirectory: taskDirectory)}

                    # Start ordinary task work with the service account's credentials.
                    ISM::Core::Security.dropToIsm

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

            targets = getRequiredTargets(neededSoftwares: neededSoftwares, sourceMap: sourceMap, firstLine: header.count('\n') + 2)
            body = <<-CODE

                    #LOADING DATABASE
                    Ism = ISM::CommandLine.new(options: Array(ISM::CommandLine::Option).new)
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
                    limit = targets.size
                    installationStarted = Time.local
                    installationClock = Time.instant
                    installationResults = Array(ISM::Core::Notification::InstallationResult).new

                    targets.each_with_index do |target, index|
                        Ism.loadSystemInformationFile

                        information = target.information
                        Ism.verifyAllowed(software: information)
                        requiredPatches = securityPatches[information.hiddenName]?
                        port = information.port
                        name = information.name
                        version = information.version
                        passNumber = information.getEnabledPassNumber
                        fullVersionName = information.fullVersionName
                        builtSoftwareDirectoryPath = \"#\{Ism.settings.rootPath\}#\{ISM::Path::BuiltSoftwaresDirectory\}#\{information.port\}/#\{information.name\}/\"
                        colouredFullVersionName = \"#\{information.fullName.colorize(ISM::Core::Colour::Default::Magenta)} /#\{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/\"

                        #START INSTALLATION PROCESS

                        Ism.updateInstallationTerminalTitle(index, limit, port, name, version, passNumber)

                        ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "software")
                        ISM::Core::Notification.softwareInstallationStarted(index, limit, port, name, version, passNumber)

                        Ism.cleanBuildingDirectory(builtSoftwareDirectoryPath)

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
                            Ism.beginSoftwareInstallation(software: information)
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

                        Ism.cleanBuildingDirectory(builtSoftwareDirectoryPath)
                        Ism.finishSoftwareInstallation(software: information, favourite: #{addFavourites} && requestedSoftwareFullVersionNames.includes?(fullVersionName))

                        ISM::Core::Notification.softwareInstallationCompleted(index, limit, port, name, version, passNumber)

                        installationResults << ISM::Core::Notification::InstallationResult.new(name: name, version: version, buildTime: buildTime)

                    end

                    Ism.rebuildKernelForInstalledRequirements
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
            generateTasksFile(tasks)

            buildTasksFile(sourceMap: sourceMap)

            runTasksFile(softwareList: neededSoftwares, outputToken: outputToken, sourceMap: sourceMap)

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "startInstallationProcess",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def buildTasksFile(sourceMap : Core::TaskSourceMap)
            if File.exists?("#{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}")
                Core::Security.runAsSuperUser {
                    Process.run(command: "/usr/bin/chattr -f -i #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                                shell: true)

                    Process.run(command: "/usr/bin/rm #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                                shell: true)
                }
            end

            taskDirectory = File.realpath(File.join(@settings.rootPath, Path::RuntimeDataDirectory))
            sourcePath = File.join(taskDirectory, "#{Filename::Task}.cr")
            binaryPath = File.join(taskDirectory, Filename::Task)
            puts
            status, diagnostics = compileTask(taskDirectory: taskDirectory, sourcePath: sourcePath, binaryPath: binaryPath)

            # Crystal also writes warnings to stderr. The exit status decides if the build failed.
            if !status.success?
                sourceMap.reportCompilation(diagnostics: diagnostics, logDirectory: File.join(@settings.rootPath, Path::LogsDirectory))
                exitProgram(code: ISM::Core::ExitCode::TaskCompilationFailure)
            end

            if !diagnostics.empty?
                Core::Notification.compilerDiagnostics(diagnostics: diagnostics)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "buildTasksFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Start before spawning so an interrupt during process creation is covered.
        private def superviseInstallation(enabled : Bool)
            Core::InstallationChildren.supervise(enabled: enabled)
            @supervisingInstallation = enabled
        end

        # Compiles the task while refreshing the terminal line until Crystal exits.
        # Example: the first frame appears immediately, even for a short build.
        private def compileTask(taskDirectory : String, sourcePath : String, binaryPath : String) : Tuple(Process::Status, String)
            success = false

            begin
                Core::Notification.taskCompilationProgress(frame: 0)
                compilerOutput = IO::Memory.new
                superviseInstallation(enabled: true)
                compiler = Process.new(command: "crystal",
                                       args: ["build", sourcePath, "--no-color", "--error-trace", "-o", binaryPath],
                                       env: {"CRYSTAL_WORKERS" => @settings.makeOptions[2..-1]},
                                       error: compilerOutput,
                                       chdir: taskDirectory)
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
        end

        private def runTasksFile(softwareList : Array(Software::Information), outputToken : String, sourceMap : Core::TaskSourceMap)
            # We first set proper rights for the binary and task file:
            #   -owned by root (uid 0 and gid 0)
            #   -suid bit set
            #   -set as immutable to don't allow any suppression
            Core::Security.runAsSuperUser {
                Process.run(command: "/usr/bin/chown 0:0 #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                            shell: true)

                Process.run(command: "/usr/bin/chmod ugo+s #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                            shell: true)

                Process.run(command: "/usr/bin/chattr -f +i #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                            shell: true)

                Process.run(command: "/usr/bin/chown 0:0 #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}.cr",
                            shell: true)

                Process.run(command: "/usr/bin/chattr -f +i #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}.cr",
                            shell: true)
            }

            logPaths = softwareList.map do |software|
                directory = File.join(@settings.rootPath, Path::LogsDirectory, software.port)
                createSystemDirectory(directory)
                File.join(directory, installationLogFilename(software: software))
            end

            process = streamInstallationTask(softwareList: softwareList, logPaths: logPaths, outputToken: outputToken, sourceMap: sourceMap)

            if !process.success?
                exitProgram(code: ISM::Core::ExitCode.taskFailure(status: process))
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "runTasksFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Keeps separate logs for each installation pass of the same software version.
        # Example: Binutils-2.45.0-Pass1.log survives when Pass2 starts.
        private def installationLogFilename(software : Software::Information) : String
            passNumber = software.getEnabledPassNumber
            if passNumber > 0
                return "#{software.versionName}-Pass#{passNumber}.log"
            end

            return "#{software.versionName}.log"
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
            flags = @settings.buildOptions
            if flags != Settings::Default::BuildOptions
                variables["CFLAGS"] ||= flags
                variables["CXXFLAGS"] ||= flags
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
            return "" if sections.values.all?(&.empty?)

            String.build do |output|
                output.puts InstallationReminder::Title.colorize(Core::Colour::Default::WarningForeground).back(Core::Colour::Default::WarningBackground)
                output.puts
                sections.each do |label, entries|
                    next if entries.empty?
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

        # Streams a generated task with stdout and stderr in a single ordered pipe.
        # Example: a compiler diagnostic reaches the same log as the compiler's regular output.
        private def streamInstallationTask(softwareList : Array(Software::Information), logPaths : Array(String), outputToken : String, sourceMap : Core::TaskSourceMap) : Process::Status
            display = Core::InstallationOutput.new(token: outputToken, logPaths: logPaths, traceReport: ->sourceMap.runtimeReport(Array(String), String, Bool))
            success = false
            display.failureReminder = ->(index : Int32, patches : Array(String)) {
                installationReminder(softwareList[index], patches)
            }
            @installationDisplay = display
            superviseInstallation(enabled: true)
            begin
                process = Process.new(command: "exec ./#{Filename::Task} 2>&1",
                                      shell: true,
                                      input: Process::Redirect::Pipe,
                                      output: Process::Redirect::Pipe,
                                      chdir: File.join(@settings.rootPath, Path::RuntimeDataDirectory))
                display.readTask(input: process.output, replies: process.input)
                status = process.wait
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
        end

        # Synchronizes distinct ports concurrently and returns successes in registration order.
        # Example: with five ports, the fifth starts after one of four workers finishes.
        def generateTasksFile(tasks : String)
            if File.exists?("#{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}.cr")
                Core::Security.runAsSuperUser {
                    Process.run(command: "/usr/bin/chattr -f -i #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}.cr",
                                shell: true)

                    Process.run(command: "/usr/bin/rm #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}.cr",
                                shell: true)
                }
            end

            File.write("#{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}.cr", tasks)

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "generateTasksFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

    end

end
