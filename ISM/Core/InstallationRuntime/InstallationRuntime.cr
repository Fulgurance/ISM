require "../../../CoreLibraries"
require "../InstallationTask/InstallationTask"

# The trusted coordinator receives data only on the manager's inherited socket.
ISM::Core::Security.restrictInstallation
ISM::Core::Security.dropToIsm

Manager = ISM::Error.startup { ISM::Core::TaskChannel.connect }
manager = Manager
plan = manager.receivePlan

unless plan.text == ISM::Core::TaskProgram.manifest
    raise IO::Error.new(ISM::Core::TaskProgram::Default::Invalid)
end

Colorize.enabled = plan.flag
ISM::Core::Terminal.forwardedProgress = plan.flag
STDOUT.sync = true

outputToken = plan.text
ISM::Core::InstallationOutput.taskToken = outputToken

at_exit do |status, failure|
    if failure
        ISM::Core::InstallationOutput.signalTaskNotification(event: "stage-failure")
        ISM::Core::InstallationOutput.sendTaskTrace(frames: failure.backtrace, reason: failure.message.to_s)
        # Crystal writes its original report after this hook. Keep it in the log through EOF.
    end
end

requestedSoftwareFullVersionNames = plan.list
Ism = ISM::Error.startup { ISM::Core::InstallationTask.new(installationManager: Manager) }

at_exit { ISM::Core::Security.restoreSystemAccess(commandLine: Ism) }
Ism.installEmergencyCleanup
ISM::Error.startup { Ism.loadPlan(plan: plan, requestedSoftwareFullVersionNames: requestedSoftwareFullVersionNames) }

securityPatches = plan.mapping
expectedInputs = ISM::Core::Worker::CompilerInputs.from_json(plan.text)
compilerIdentity = ISM::Core::Worker.compilerIdentity(inputs: ISM::Core::Worker.compilerInputs(expected: expectedInputs))
apiIdentity = plan.text
rebuild = plan.flag
freshBuilds = Array(Tuple(String, String)).new(plan.count) { {plan.text, plan.text} }
declarativeItems = Set(Int32).new
workers = Array(ISM::Core::Worker?).new
targets = Array(ISM::Software).new

at_exit { workers.each { |item| item.try(&.close) } }

plan.count.times do |index|
    parent = plan.text
    path = plan.text
    target = ISM::Error.startup do
        case parent
        when "ISM::Software"
            ISM::Software.new(informationPath: path)
        when "ISM::SemiVirtualSoftware"
            ISM::SemiVirtualSoftware.new(informationPath: path)
        when "ISM::VirtualSoftware"
            ISM::VirtualSoftware.new(informationPath: path)
        when "ISM::KernelSourcesSoftware"
            ISM::KernelSourcesSoftware.new(informationPath: path)
        when "ISM::PackagedSoftware"
            ISM::PackagedSoftware.new(informationPath: path)
        when "ISM::PackagedFirmware"
            ISM::PackagedFirmware.new(informationPath: path)
        when "ISM::LanguagePackage::Python"
            ISM::LanguagePackage::Python.new(informationPath: path)
        when "ISM::LanguagePackage::Perl"
            ISM::LanguagePackage::Perl.new(informationPath: path)
        when "ISM::LanguagePackage::PipBootstrap"
            ISM::LanguagePackage::PipBootstrap.new(informationPath: path)
        else
            raise IO::Error.new(ISM::Core::InstallationPlan::Default::Invalid)
        end
    end

    targets << target
    target.sourceDigests.merge!(plan.mapping)
    target.sourceLimits.merge!(plan.mapping)
    information = target.information
    information.bootstrapReleases.merge!(plan.mapping)
    information.providerSelections.merge!(plan.mapping)
    information.providerFingerprint = plan.text

    plan.count.times do
        name = plan.text

        if plan.flag
            information.enableOption(optionName: name)
        else
            information.disableOption(optionName: name)
        end
    end

    selections = plan.list

    unless selections.empty?
        information.selectedDependencies = selections
    end

    declarative = plan.flag

    unless declarative == information.declarative?
        raise IO::Error.new(ISM::Core::InstallationPlan::Default::Invalid)
    end

    if declarative
        declarativeItems << index
        workers << nil
    else
        information.compilationGrants = plan.text
        target.installerChecksums.merge!(plan.mapping)
        target.measurementRecipe = plan.text
        workers << ISM::Core::Worker.new(recipe: plan.text, compiler: compilerIdentity, permissions: plan.text)
    end
end

plan.finish

if targets.empty?
    raise IO::Error.new(ISM::Core::InstallationPlan::Default::Invalid)
end

offlineRoot = File.realpath(path: Ism.hostSettings.targetPath)

ISM::Core::Linux::Mount.transaction(root: offlineRoot) do
    plan.data.clear
    ISM::Core::TaskWorkspace.prepareBase

    slots = ISM::Core::Worker.compilerIdentities
    assessed = Set(String).new
    queue = Deque(ISM::Core::Worker).new
    active = Array(ISM::Core::Worker).new

    workers.each do |item|
        if item && assessed.add?(item.key) && !item.cached?
            queue << item
        end
    end

    Ism.softwarePlannedForInstallation = targets.map do |targetSoftware|
        targetSoftware.information
    end

    ISM::Software::Publication.plan(software: Ism.softwarePlannedForInstallation)

    limit = targets.size
    installationStarted = Time.local
    installationClock = Time.instant
    installationResults = Array(ISM::Core::Notification::InstallationResult).new

    targets.each_with_index do |target, index|
        Ism.loadSystemInformationFile

        if index == 0 && offlineRoot != "/" && Ism.targetSystemInformation.handleChroot
            mounts = ISM::Software::ChrootMounts.new(root: offlineRoot)

            mounts.checkTargets
            mounts.prepare
        end

        information = target.information
        Ism.verifyAllowed(software: information)
        requiredPatches = securityPatches[information.patchSelectionKey]?
        port = information.port
        name = information.name
        version = information.version
        passNumber = information.getEnabledPassNumber
        fullVersionName = information.fullVersionName
        colouredFullVersionName = information.colouredFullVersionName

        #START INSTALLATION PROCESS

        ISM::Core::InstallationOutput.signal(token: outputToken, event: "software")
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

        if queue.first? == worker
            queue.shift
        end

        worker.start(identity: slots.first?)
        worker.ready
        ISM::Core::Worker.prepareAhead(queue: queue, active: active, slots: slots)

        Ism.updateInstallationTerminalTitle(index, limit, port, name, version, passNumber)
        ISM::Core::Notification.softwareInstallationStarted(index, limit, port, name, version, passNumber)

        manager.request(operation: ISM::Core::TaskChannel::Operation::Prepare)

        information.protectionHistory = manager.protections

        checkpoint = ISM::Software::InstallationCheckpoint::Session.new(target, apiIdentity + information.protectionHistory + worker.key)
        fresh = freshBuilds.includes?({fullVersionName, information.getEnabledPass})
        bypass = fresh || manager.rotating?
        resumed = checkpoint.resume(force: bypass)

        if resumed
            target.check
            if requiredPatches
                ISM::Core::Security::Assessment.verifyApplied(software: information, required: requiredPatches)
            end
        else
            unless manager.rotating? || (fresh && !rebuild)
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
                    ISM::Software::ChrootMounts.withPhase(root: offlineRoot) do
                        target.withToolPhase(phase: ISM::Software::LocalTools::Default::Prepare) do
                            worker.run(target: target, phase: "prepare")
                        end
                    end
                rescue exception
                    ISM::Error.reportStep(exception, ISM::Error::Default::Step::Prepare, information.colouredFullVersionName, colouredFullVersionName)
                end

                checkpoint.advance("prepare", "configure")
                begin
                    ISM::Core::InstallationOutput.signal(token: outputToken, event: "stage-output")

                    if manager.rotating?
                        manager.request(operation: ISM::Core::TaskChannel::Operation::NextPhase)
                    end

                    ISM::Software::ChrootMounts.withPhase(root: offlineRoot) do
                        target.withToolPhase(phase: ISM::Software::LocalTools::Default::Configure) do
                            worker.run(target: target, phase: "configure")
                        end
                    end
                    ISM::Core::InstallationOutput.signal(token: outputToken, event: "end-stage-output")
                rescue exception
                    ISM::Error.reportStep(exception, ISM::Error::Default::Step::Configure, information.colouredFullVersionName, colouredFullVersionName)
                end

                buildClock = Time.instant

                checkpoint.advance("configure", "build")
                begin
                    ISM::Core::InstallationOutput.signal(token: outputToken, event: "stage-output")

                    if manager.rotating?
                        manager.request(operation: ISM::Core::TaskChannel::Operation::NextPhase)
                    end

                    ISM::Software::ChrootMounts.withPhase(root: offlineRoot) do
                        target.withToolPhase(phase: ISM::Software::LocalTools::Default::Build) do
                            worker.run(target: target, phase: "build")
                        end
                    end
                    ISM::Core::InstallationOutput.signal(token: outputToken, event: "end-stage-output")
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

                ISM::Software::ChrootMounts.withPhase(root: offlineRoot) do
                    target.withToolPhase(phase: ISM::Software::LocalTools::Default::Stage) do
                        worker.run(target: target, phase: "prepareInstallation")
                        target.stageServices
                    end
                end
            rescue exception
                ISM::Error.reportStep(exception, ISM::Error::Default::Step::PrepareInstallation, information.colouredFullVersionName, colouredFullVersionName)
            end

            if measured
                ISM::Core::Measurement.completeBuild
                ISM::Core::Measurement.finishSession(success: true)
            end
        ensure
            worker.close
            Ism.endBuildEnvironment
        end

        begin
            directoryNumber, symlinkNumber, fileNumber, totalSize = target.recordInstallationInformation
            Ism.recordInstallationDetails(directoryNumber, symlinkNumber, fileNumber, totalSize)
        rescue exception
            ISM::Error.reportStep(exception, ISM::Error::Default::Step::RecordInstallationInformation, information.colouredFullVersionName, colouredFullVersionName)
        end

        begin
            ISM::Core::InstallationOutput.signal(token: outputToken, event: "stage-output")

            checkpoint.discard
            manager.request(ISM::Core::TaskChannel::Operation::BeginInstallation)
            Ism.notePendingInstallation(information)
            target.withToolPhase(phase: ISM::Software::LocalTools::Default::Install) do
                target.publish
            end
            ISM::Core::InstallationOutput.signal(token: outputToken, event: "end-stage-output")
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
    ISM::Core::InstallationOutput.signal(token: outputToken, event: "report")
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
end
