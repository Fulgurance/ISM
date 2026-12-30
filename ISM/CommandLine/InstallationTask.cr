module ISM

    class CommandLine

        # The same reviewed installer moves from the planning profile to the mounted target.
        @analysedInstallers = Hash(Tuple(String, String, String), Tuple(Array(String), Hash(String, String))).new

        def analyseInstallers(*, plan : Array(Software::Information), visible : Bool = true)
            @analysedInstallers.clear
            selected = plan.reject(&.declarative?).uniq(&.requireFilePath)

            if selected.empty?
                return
            end

            Core::FileWorker.verify
            resolveBuildControls(plan: plan)

            if Integrity.dependencyPreflight || buildSettings.filesystemIsolation != Core::Security::Policy::Default::Off
                if first = selected.find { |item| !item.platformRequirements.empty? }
                    raise ArgumentError.new(Default::MissingBuildSeed % {first.fullVersionName, first.platformRequirements.to_a.sort.join(", ")})
                end
            end

            progress = InstallerAnalyser::Progress.new(total: selected.size, visible: visible)

            selected.each do |software|
                file = software.requireFilePath
                lines, tree = progress.snapshot(software: software.fullVersionName, path: file, generated: software.languageInstaller)
                @analysedInstallers[{software.port, software.name, software.version}] = {lines, Core::InstallerChecksums.calculate(lines: lines, root: tree)}
            end

            progress.finish
        rescue rejection : InstallerAnalyser::Rejected
            InstallerAnalyser.report(error: rejection)
            exitProgram(code: Core::ExitCode::TaskCompilationFailure)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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

        private def getRequiredTargets(declarative : Set(Int32), neededSoftwares : Array(Software::Information)) : String
            requiredTargetArrayResult = String::Builder.new
            requiredTargetArrayResult << "targets = ISM::Error.startup { ["
            requiredTargetOptionsResult = String::Builder.new
            requiredTargetOptionsResult << "\n"
            workers = Array(String).new

            neededSoftwares.each_with_index do |software, index|
                if software.declarative?
                    declarative << index
                end

                constructor = "ISM::VirtualSoftware"
                checksums = Hash(String, String).new

                if declarative.includes?(index)
                    workers << "nil"
                else
                    fileContent, checksums = @analysedInstallers.fetch({software.port, software.name, software.version}) do
                        lines = software.languageInstaller || PatchInformation.readRegular(path: software.requireFilePath).lines
                        tree = InstallerAnalyser.analyse(software: software.fullVersionName, path: software.requireFilePath, lines: lines, generated: !software.languageClass.nil?)
                        {lines, Core::InstallerChecksums.calculate(lines: lines, root: tree)}
                    end

                    unless software.compilationGrants.empty?
                        unless Core::CallFilter.selection(restrict: buildSettings.individualArgumentRestrictions != Core::Security::Policy::Default::Off, software: software, installer: fileContent.join('\n')).try(&.to_json) == software.compilationGrants
                            raise ArgumentError.new(Core::CallFilter::Default::Invalid % software.fullVersionName)
                        end
                    end

                    tree = Crystal::Parser.parse(fileContent.join('\n')).as(Crystal::ClassDef)
                    constructor = tree.superclass.to_s

                    unless InstallerAnalyser::Default::Parents.includes?(constructor)
                        raise ArgumentError.new(Core::Worker::Default::Invalid)
                    end

                    plan = InstallerAnalyser::WorkerPlan.new

                    tree.accept(plan)

                    recipe = fileContent.join('\n').sub(/^([ \t]*class[ \t]+Target[ \t]*<[ \t]*)ISM::[A-Za-z:]+/) { |header| header.sub(constructor, "ISM::Software") }
                    requiredTargetOptionsResult << "targets[#{index}].measurementRecipe = #{Digest::SHA512.hexdigest(fileContent.join('\n')).inspect}\n"
                    workers << "ISM::Core::Worker.new(recipe: #{recipe.inspect}, compiler: compilerIdentity, permissions: #{plan.permissions.to_json.inspect})"
                end

                unless index.zero?
                    requiredTargetArrayResult << ",\n"
                end
                requiredTargetArrayResult << "#{constructor}.new(#{software.filePath.inspect})"
                if index == neededSoftwares.size - 1
                    requiredTargetArrayResult << "] }"
                end

                sourceEvidence(software: software).each do |file, digest|
                    requiredTargetOptionsResult << "targets[#{index}].sourceDigests[#{file.inspect}] = #{digest.inspect}\n"
                end

                software.bootstrapReleases.each do |name, release|
                    requiredTargetOptionsResult << "targets[#{index}].information.bootstrapReleases[#{name.inspect}] = #{release.inspect}\n"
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

                # Keep the analysed recipe fingerprints for checkpoint validation.
                if declarative.includes?(index)
                    next
                end

                requiredTargetOptionsResult << "targets[#{index}].information.compilationGrants = #{software.compilationGrants.inspect}\n"

                checksums.each do |name, digest|
                    requiredTargetOptionsResult << "targets[#{index}].installerChecksums[#{name.inspect}] = #{digest.inspect}\n"
                end
            end

            return String.build do |output|
                output << requiredTargetArrayResult.to_s << requiredTargetOptionsResult.to_s
                output << "\nworkers = ISM::Error.startup { Array(ISM::Core::Worker?){#{workers.join(", ")}} }\n"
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

            lines << "securityPatches = Hash(String, String).new"
            review = @securityAssessment

            if review
                review.expected.each do |name, digest|
                    lines << "securityPatches[#{name.inspect}] = #{digest.inspect}"
                end
            end

            return lines.join("\n")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        @reviewedPermissions = Hash(Tuple(String, String), String).new

        private def reviewCompilationPolicies(plan)
            mode = buildSettings.individualCompilationPolicies

            if mode == Core::Security::Policy::Default::Off
                plan.each { |item| item.compilationGrants = String.new }
                return
            end

            plan.reject(&.declarative?).each do |item|
                key = {item.fullVersionName, item.getEnabledPass}
                selected = Core::CallFilter.selection(restrict: buildSettings.individualArgumentRestrictions != Core::Security::Policy::Default::Off, software: item)
                snapshot = selected.try(&.to_json) || String.new

                if previous = @reviewedPermissions[key]?
                    unless snapshot == previous
                        raise ArgumentError.new(Core::CallFilter::Default::Invalid % item.fullVersionName)
                    end

                    item.compilationGrants = previous
                    next
                end

                if selected
                    prior = Core::CallFilter::Grants.new
                    path = item.installedFilePath

                    if File.file?(path)
                        record = Integrity.authenticate(path: path, content: PatchInformation.readRegular(path: path))

                        unless record.compilationGrants.empty?
                            prior = Core::CallFilter::Grants.from_json(record.compilationGrants)
                        end
                    end

                    displayed = false

                    selected.each do |id, calls|
                        added = calls - (prior[id]? || [] of String)

                        unless added.empty?
                            unless displayed
                                Core::Display.heading(text: Core::CallFilter::Default::Review)
                                puts "    #{item.colouredFullVersionName}"
                                displayed = true
                            end

                            phase, _, command = id.partition('/')
                            label = Software::LocalTools::Default::Phases.find! { |name| name.upcase == phase }

                            Core::Interface.field(label: Core::CallFilter::Default::Phase, value: label, colour: Core::Colour::Default::Purple)
                            Core::Interface.field(label: Core::CallFilter::Default::Command, value: command)
                            added.each_slice(4).with_index do |group, index|
                                Core::Interface.field(label: index.zero? ? Core::CallFilter::Default::Added : "", value: "+ #{group.join(", ")}", colour: Core::Colour::Default::Amber)
                            end
                        end
                    end
                elsif mode == Core::Security::Policy::Default::Required
                    raise ArgumentError.new(Core::CallFilter::Default::Missing % item.fullVersionName)
                else
                    puts (Core::CallFilter::Default::Skipped % item.fullVersionName).colorize(Core::Colour::Default::Amber)
                end

                item.compilationGrants = snapshot
                @reviewedPermissions[key] = snapshot
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        # Cleanup runs on the machine hosting ISM, even when the target is a separate root.
        def verifyTaskCleanup(plan : Array(Software::Information))
            if plan.all?(&.declarative?)
                return
            end
            Core::Security.runAsSuperUser(propagate: true) do
                Software::Accounts.new(name: Default::Name, user: true, root: "/").verifyService
            end

            unless Core::Worker.available?
                raise IO::Error.new(Core::Worker::Default::Missing)
            end

            Core::FileWorker.verify
            resolveBuildControls(plan: plan)

            reviewCompilationPolicies(plan: plan)

            if buildSettings.processIsolation != Core::Security::Policy::Default::Off
                Core::Worker.identities
            end

            if buildSettings.resourceRestrictions != Core::Security::Policy::Default::Off && !File::Info.executable?(Core::Worker::Default::Limiter)
                raise IO::Error.new(Core::Worker::Default::MissingLimits)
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

        def startInstallationProcess(neededSoftwares : Array(Software::Information), addFavourites : Bool = false, withoutCheckpoint : Bool = false, rebuild : Bool = false)
            Storage::Registry.verify

            unless @sourcesReady
                if @sourceQueue.empty?
                    collectSources(plan: neededSoftwares)
                end

                prepareSources
            end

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
                if @hostSettings.autoBuildKernel && kernelIsSelected
                    rebuildKernelForInstalledRequirements
                end
                return
            end

            freshBuilds = withoutCheckpoint ? @requestedSoftwares.map { |request| {request.fullVersionName, request.getEnabledPass} } : Array(Tuple(String, String)).new

            apiDigest = Digest::SHA512.new

            # Fingerprint the same core imports that the generated task loads.
            manifest = File.join("/", Path::LibraryDirectory, Filename::CoreLibraries)

            File.each_line(filename: manifest) do |line|
                apiDigest.update(line)
                source = Default::SourceImport.match(line)

                if source
                    path = File.join("/", Path::LibraryDirectory, source[1] + Default::SourceSuffix)
                    apiDigest.update(File.read(filename: path))
                end
            end

            apiDigest.update(Core::Embedded.manifest)

            compilerInputs = Core::Worker.compilerInputs

            apiDigest.update(Core::Worker.compilerIdentity(inputs: compilerInputs))
            apiDigest.update(Core::Worker::Default::Runtime)
            apiDigest.update(File.read(filename: Core::Worker::Default::Launcher))

            outputToken = Random::Secure.hex(16)
            verifyTaskCleanup(neededSoftwares)
            Core::Security.restrictInstallation
            workspace = Core::TaskWorkspace.create

            @taskCleanup = ->do
                begin
                    workspace.close
                    nil
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

            taskDirectory = workspace.directory
            sourceMap = Core::TaskSourceMap.new(directory: taskDirectory)
            corePath = ::Path.new(manifest).relative_to(base: taskDirectory)
            header = <<-CODE
                    require #{("./#{corePath}").inspect}

                    # Start ordinary task work with the service account's credentials.
                    ISM::Core::Embedded.configure(source: #{File.realpath(Core::Embedded::Default::Executable).inspect}, manifest: #{Core::Embedded.manifest.inspect})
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

                    # Constructors can expand version families while reading package descriptors.
                    Ism = ISM::Error.startup { ISM::CommandLine.new(options: Array(ISM::CommandLine::Option).new) }
                    Ism.installationManager = manager

                    at_exit { ISM::Core::Security.restoreSystemAccess(commandLine: Ism) }
                    Ism.installEmergencyCleanup
                    ISM::Error.startup { Ism.loadTaskSettings(expectedRoot: #{@hostSettings.targetPath.inspect}) }

                    Ism.setBuildControls(filesystem: #{buildSettings.filesystemIsolation.inspect}, processes: #{buildSettings.processIsolation.inspect}, limits: #{buildSettings.resourceRestrictions.inspect}, filtering: #{buildSettings.systemCallFiltering.inspect}, individual: #{buildSettings.individualCompilationPolicies.inspect}, restrictions: #{buildSettings.individualArgumentRestrictions.inspect}, measurement: #{buildSettings.compilationMeasurement.inspect}, backend: #{measurementBackend.inspect})
                    Ism.planningSoftware = true

                    Ism.loadBaseDirectories
                    Ism.loadPortsDatabase
                    Ism.loadSoftwareDatabase
                    Ism.loadInstalledSoftwareDatabase
                    Ism.loadPendingSoftwareInstallations

                    Ism.requestedSoftwares = requestedSoftwareFullVersionNames.map { |entry| Ism.getSoftwareInformation(userEntry: entry) }
                    #{versionReplacementInstructions}
                    #{securityInstructions}

                    expectedInputs = ISM::Core::Worker::CompilerInputs.from_json(#{compilerInputs.to_json.inspect})
                    compilerIdentity = ISM::Core::Worker.compilerIdentity(inputs: ISM::Core::Worker.compilerInputs(expected: expectedInputs))
                    #LOADING TARGETS, ADDITIONAL INFORMATION INDEX AND NEEDED OPTIONS
                    CODE

            declarative = Set(Int32).new
            targets = getRequiredTargets(declarative: declarative, neededSoftwares: neededSoftwares)

            body = <<-CODE

                    Ism.softwarePlannedForInstallation = targets.map do |targetSoftware|
                        targetSoftware.information
                    end

                    ISM::Software::Publication.plan(software: Ism.softwarePlannedForInstallation)

                    freshBuilds = Array(Tuple(String, String)).new#{freshBuilds.map { |entry| " << #{entry.inspect}" }.join}
                    declarativeItems = Set(Int32).new#{declarative.map { |item| " << #{item}" }.join}
                    limit = targets.size
                    installationStarted = Time.local
                    installationClock = Time.instant
                    installationResults = Array(ISM::Core::Notification::InstallationResult).new

                    at_exit { workers.each { |item| item.try(&.close) } }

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
                        worker = workers[index].not_nil!

                        worker.start
                        worker.ready

                        if Ism.buildSettings.filesystemIsolation != ISM::Core::Security::Policy::Default::Off
                            workers[index + 1]?.try(&.start)
                        end

                        Ism.updateInstallationTerminalTitle(index, limit, port, name, version, passNumber)
                        ISM::Core::Notification.softwareInstallationStarted(index, limit, port, name, version, passNumber)

                        manager.request(operation: ISM::Core::TaskChannel::Operation::Prepare)

                        information.protectionHistory = manager.protections

                        checkpoint = ISM::Software::InstallationCheckpoint::Session.new(target, "#{apiDigest.hexfinal}" + information.protectionHistory + worker.key)
                        fresh = freshBuilds.includes?({fullVersionName, information.getEnabledPass})
                        bypass = fresh || manager.rotating?
                        resumed = checkpoint.resume(force: bypass)

                        if resumed
                            target.check
                            if requiredPatches
                                ISM::Core::Security::Assessment.verifyApplied(software: information, required: requiredPatches)
                            end
                        else
                            unless manager.rotating? || (fresh && !#{rebuild})
                                checkpoint.start
                            end

                            #Setup
                            begin
                                target.setup
                            rescue exception
                                ISM::Error.reportStep(exception, ISM::Error::Default::Step::Setup, information.colouredFullVersionName, colouredFullVersionName)
                            end

                            checkpoint.advance("setup", "download")
                            begin
                                target.stageSources
                            rescue exception
                                ISM::Error.reportStep(exception, ISM::Error::Default::Step::Download, information.colouredFullVersionName, colouredFullVersionName)
                            end

                            checkpoint.advance("download", "check")
                            begin
                                target.check
                            rescue exception
                                ISM::Error.reportStep(exception, ISM::Error::Default::Step::Check, information.colouredFullVersionName, colouredFullVersionName)
                            end

                            checkpoint.advance("check", "extract")
                            begin
                                target.unpackSources
                            rescue exception
                                ISM::Error.reportStep(exception, ISM::Error::Default::Step::Extract, information.colouredFullVersionName, colouredFullVersionName)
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
                                ISM::Error.reportStep(exception, ISM::Error::Default::Step::Patch, information.colouredFullVersionName, colouredFullVersionName)
                            end

                        end

                        measured = !resumed && !Ism.measurementBackend.empty?

                        if measured
                            ISM::Core::Measurement.beginSession(info: information, digest: target.measurementRecipe, backend: Ism.measurementBackend, mode: ISM::Core::Measurement::Default::Installation, expected: 1)
                        end

                        Ism.beginBuildEnvironment(software: information)
                        begin
                            buildTime = checkpoint.duration

                            unless resumed
                                checkpoint.advance("patch", "prepare")
                                begin
                                    target.withToolPhase(phase: ISM::Software::LocalTools::Default::Prepare) do
                                        worker.run(target: target, phase: "prepare")
                                    end
                                rescue exception
                                    ISM::Error.reportStep(exception, ISM::Error::Default::Step::Prepare, information.colouredFullVersionName, colouredFullVersionName)
                                end

                                checkpoint.advance("prepare", "configure")
                                begin
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "stage-output")

                                    if manager.rotating?
                                        manager.request(operation: ISM::Core::TaskChannel::Operation::NextPhase)
                                    end

                                    target.withToolPhase(phase: ISM::Software::LocalTools::Default::Configure) do
                                        worker.run(target: target, phase: "configure")
                                    end
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "end-stage-output")
                                rescue exception
                                    ISM::Error.reportStep(exception, ISM::Error::Default::Step::Configure, information.colouredFullVersionName, colouredFullVersionName)
                                end

                                buildClock = Time.instant

                                checkpoint.advance("configure", "build")
                                begin
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "stage-output")

                                    if manager.rotating?
                                        manager.request(operation: ISM::Core::TaskChannel::Operation::NextPhase)
                                    end

                                    target.withToolPhase(phase: ISM::Software::LocalTools::Default::Build) do
                                        worker.run(target: target, phase: "build")
                                    end
                                    ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "end-stage-output")
                                rescue exception
                                    ISM::Error.reportStep(exception, ISM::Error::Default::Step::Build, information.colouredFullVersionName, colouredFullVersionName)
                                end

                                buildTime = Time.instant - buildClock
                                unless manager.rotating?
                                    checkpoint.save(buildTime)
                                end
                            end

                            begin
                                if manager.rotating? && !resumed
                                    manager.request(operation: ISM::Core::TaskChannel::Operation::NextPhase)
                                end

                                target.withToolPhase(phase: ISM::Software::LocalTools::Default::Stage) do
                                    worker.run(target: target, phase: "prepareInstallation")
                                    target.stageServices
                                end
                            rescue exception
                                ISM::Error.reportStep(exception, ISM::Error::Default::Step::PrepareInstallation, information.colouredFullVersionName, colouredFullVersionName)
                            end

                            if measured
                                ISM::Core::Measurement.completeBuild
                                ISM::Core::Measurement.finishSession(success: true)
                            end
                        ensure
                            Ism.endBuildEnvironment
                        end

                        begin
                            directoryNumber, symlinkNumber, fileNumber, totalSize = target.recordInstallationInformation
                            Ism.recordInstallationDetails(directoryNumber, symlinkNumber, fileNumber, totalSize)
                        rescue exception
                            ISM::Error.reportStep(exception, ISM::Error::Default::Step::RecordInstallationInformation, information.colouredFullVersionName, colouredFullVersionName)
                        end

                        begin
                            ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "stage-output")

                            checkpoint.discard
                            manager.request(ISM::Core::TaskChannel::Operation::BeginInstallation)
                            Ism.notePendingInstallation(information)
                            target.withToolPhase(phase: ISM::Software::LocalTools::Default::Install) do
                                target.publish
                            end
                            ISM::Core::InstallationOutput.signal(token: "#{outputToken}", event: "end-stage-output")
                        rescue exception
                            ISM::Error.reportStep(exception, ISM::Error::Default::Step::Install, information.colouredFullVersionName, colouredFullVersionName)
                        end

                        begin
                            target.recordNeededKernelOptions
                        rescue exception
                            ISM::Error.reportStep(exception, ISM::Error::Default::Step::RecordNeededKernelOptions, information.colouredFullVersionName, colouredFullVersionName)
                        end

                        begin
                            target.releaseWorkspace
                        rescue exception
                            ISM::Error.reportStep(exception, ISM::Error::Default::Step::Clean, information.colouredFullVersionName, colouredFullVersionName)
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
                    ISM::Software::Publication.flush
                    manager.request(ISM::Core::TaskChannel::Operation::CheckKernel)
                    manager.close
                    libraryReport = Ism.verifyInstalledLibraries

                    ISM::Software::Publication.notices(software: Ism.softwarePlannedForInstallation)

                    restartReport = Ism.libraryRestarts.report(root: File.realpath(Ism.hostSettings.targetPath))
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
                        logPath: File.join(Ism.hostSettings.targetPath, ISM::Path::LogsDirectory),
                        libraryReport: libraryReport,
                        restartReport: restartReport
                    )
                    ISM::Software::Configuration::Evolution.summary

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
                sourceMap.reportCompilation(diagnostics: diagnostics, logDirectory: File.join(@hostSettings.targetPath, Path::LogsDirectory))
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
                environment["CRYSTAL_WORKERS"] = Core::Parallelism.resolve(settings: @hostSettings)
                mask = LibC.umask(0o077)

                begin
                    ISM::Log.event(kind: ISM::Log::Default::Command, status: ISM::Log::Default::Started, detail: ISM::Log::Default::Compiler)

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

                ISM::Log.event(kind: ISM::Log::Default::Command, status: status.success? ? ISM::Log::Default::Completed : ISM::Log::Default::Failed, detail: ISM::Log::Default::Compiler)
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
                directory = File.join(@hostSettings.targetPath, Path::LogsDirectory, software.port)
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

        # Explicit exceptions require an active, unambiguous dependency of this build.
        private def verifyBuildResources(consumer : Software::Information)
            active = Integrity.declarations(consumer: consumer).select do |_, _, option|
                !option || consumer.option(optionName: option)
            end

            if active.empty?
                return
            end

            inventory = completedInstalledSoftwares.group_by(&.fullName.downcase)
            dependencies = consumer.buildDependencies

            active.map(&.[0]).uniq.each do |name|
                providers = dependencies.select { |edge| edge.fullName == name }.flat_map do |edge|
                    installedRemovalMatches(dependency: edge, inventory: inventory)
                end.uniq(&.fullVersionName)

                unless providers.size == 1
                    raise IO::Error.new(Integrity::Default::ResourceError % name)
                end

                provider = providers.first
                visible = Integrity.resources(consumer: consumer, provider: provider, direct: true)

                Integrity.checkResources(entries: visible)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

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

        private def dependencyProviders(software, inventory, required)
            providers = Array(Software::Information).new
            dependencies = required ? software.buildDependencies : software.installedChoiceDependencies

            dependencies.each do |edge|
                matches = installedRemovalMatches(dependency: edge, inventory: inventory)

                if required && matches.empty? && edge.options.empty? && (release = software.bootstrapReleases[edge.fullName]?)
                    matches = inventory.fetch(edge.fullName.downcase, [] of Software::Information).select do |item|
                        item.passEnabled && item.version == release && !blocked?(software: item)
                    end
                end

                if matches.size > 1
                    selected = edge.providerVersion.empty? ? edge.version : edge.providerVersion

                    matches = matches.select { |item| item.version == selected }
                end

                if matches.size == 1
                    providers << matches.first
                elsif required || !matches.empty?
                    raise IO::Error.new(Integrity::Default::ResourceError % edge.fullName)
                end
            end

            providers.uniq(&.fullVersionName)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def prepareDependencyView(session, consumer)
            inventory = completedInstalledSoftwares.group_by(&.fullName.downcase)
            direct = dependencyProviders(software: consumer, inventory: inventory, required: true)
            pending = direct.dup
            seen = direct.map(&.fullVersionName).to_set
            indirect = Array(Software::Information).new

            Integrity.declarations(consumer: consumer).each do |name, _, option|
                if (!option || consumer.option(optionName: option)) && direct.count { |provider| provider.fullName == name } != 1
                    raise IO::Error.new(Integrity::Default::ResourceError % name)
                end
            end

            seen << consumer.fullVersionName

            while provider = pending.shift?
                dependencyProviders(software: provider, inventory: inventory, required: false).each do |dependency|
                    if seen.add?(dependency.fullVersionName)
                        indirect << dependency
                        pending << dependency
                    end
                end
            end

            Integrity.prepareDependencyView(session: session, consumer: consumer, direct: direct, indirect: indirect)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def serveInstallation(dependencySession, channel : Core::TaskChannel, declarative : Set(Int32), plan : Array(Software::Information), addFavourites : Bool)
            kernelItems = Set(Int32).new

            plan.each_with_index { |item, index| 
                if item.type == "KernelSoftware"
                    kernelItems << index
                end
             }

            offlinePasses = Set(Int32).new

            if File.realpath(@hostSettings.targetPath) != "/"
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
                    path = File.join(@hostSettings.targetPath, Path::BuiltSoftwaresDirectory, software.port, software.name)
                    cleanBuildingDirectory(path)

                    if operation.prepare?
                        if dependencySession
                            prepareDependencyView(session: dependencySession, consumer: software)
                        else
                            verifyBuildResources(consumer: software)
                        end

                        channel.viewPath = dependencySession.try(&.view)
                        channel.protections = Core::Security::Policy.history(
                            dependencySession: !!dependencySession.try(&.view) && dependencySession.try(&.implementation) != Core::Security::Policy::Default::Copy, review: !!@securityAssessment, settings: buildSettings,
                            individual: !software.compilationGrants.empty?,
                            unavailable: !!@securityAssessment.try(&.unavailable.includes?(software.fullName)),
                            metadata: !@sourceKeys.has_key?(software.fullVersionName),
                            empty: !!dependencySession && !dependencySession.view, evidence: implementationEvidence(dependencySession: dependencySession))
                    end
                when .next_phase?
                    Integrity.nextFusePhase(session: dependencySession.not_nil!)
                when .begin_installation?
                    if declarative.includes?(index)
                        software.protectionHistory = Core::Security::Policy.history(
                            dependencySession: false, review: !!@securityAssessment, settings: buildSettings,
                            individual: !software.compilationGrants.empty?,
                            unavailable: !!@securityAssessment.try(&.unavailable.includes?(software.fullName)),
                            metadata: true)

                        verifyBuildResources(consumer: software)
                    elsif dependencySession
                        Integrity.releaseView(session: dependencySession)
                    end

                    beginSoftwareInstallation(software)
                when .register_software?
                    registerSoftware(software)
                when .open_publication?
                    Storage::Registry.verify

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
                       (!software.passEnabled || @hostSettings.targetPath == "/" || targetSystemInformation.handleChroot)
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
                    if @hostSettings.autoBuildKernel && kernelIsSelected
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
                    if @hostSettings.autoBuildKernel && kernelIsSelected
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
                begin
                    installationReminder(softwareList[index], patches)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            }
            @installationDisplay = display
            superviseInstallation(enabled: true)
            begin
                reader, writer = IO.pipe(write_blocking: true)

                begin
                    status = UNIXSocket.pair do |parent, child|
                        channel = Core::TaskChannel.new(parent)
                        ISM::Log.event(kind: ISM::Log::Default::Command, status: ISM::Log::Default::Started, detail: ISM::Log::Default::BuildTask)

                        process = workspace.launch(digest, writer, child)
                        writer.close
                        result = Channel(Exception?).new(1)

                        spawn do
                            begin
                                Integrity.withDependencySession do |dependencySession|
                                    if dependencySession
                                        dependencySession.cancel = ->{
                                            unless process.terminated?
                                                process.signal(Signal::KILL)
                                            end

                                            nil
                                        }
                                    end

                                    serveInstallation(dependencySession: dependencySession, channel: channel, declarative: declarative, plan: softwareList, addFavourites: addFavourites)
                                end

                                result.send(nil)
                            rescue error
                                channel.close
                                result.send(error)
                            end
                        end
                        begin
                            display.readTask(input: reader, replies: process.input)
                            outcome = process.wait

                            ISM::Log.event(kind: ISM::Log::Default::Command, status: outcome.success? ? ISM::Log::Default::Completed : ISM::Log::Default::Failed, detail: ISM::Log::Default::BuildTask)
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
