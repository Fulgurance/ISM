module ISM

    class CommandLine

        # The same reviewed installer moves from the planning profile to the mounted target.
        @analysedInstallers = Hash(Tuple(String, String, String), Tuple(Array(String), Hash(String, String), String, String)).new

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
                @analysedInstallers[{software.port, software.name, software.version}] = installerDetails(lines: lines, tree: tree)
            end

            progress.finish
        rescue rejection : InstallerAnalyser::Rejected
            InstallerAnalyser.report(error: rejection)
            exitProgram(code: Core::ExitCode::TaskCompilationFailure)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def installerDetails(lines, tree)
            constructor = tree.as(Crystal::ClassDef).superclass.to_s

            unless InstallerAnalyser::Default::Parents.includes?(constructor)
                raise ArgumentError.new(Core::Worker::Default::Invalid)
            end

            permissions = InstallerAnalyser::WorkerPlan.new

            tree.accept(permissions)
            {lines, Core::InstallerChecksums.calculate(lines: lines, root: tree), constructor, permissions.permissions.to_json}
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def appendTarget(plan, software)
            constructor = "ISM::VirtualSoftware"
            checksums = Hash(String, String).new
            permissions = original = recipe = String.new

            unless software.declarative?
                lines, checksums, constructor, permissions = @analysedInstallers.fetch({software.port, software.name, software.version}) do
                    content = software.languageInstaller || PatchInformation.readRegular(path: software.requireFilePath).lines
                    tree = InstallerAnalyser.analyse(software: software.fullVersionName, path: software.requireFilePath, lines: content, generated: !software.languageClass.nil?)

                    installerDetails(lines: content, tree: tree)
                end

                original = lines.join('\n')

                unless software.compilationGrants.empty?
                    unless Core::CallFilter.selection(restrict: buildSettings.individualArgumentRestrictions != Core::Security::Policy::Default::Off, software: software, installer: original).try(&.to_json) == software.compilationGrants
                        raise ArgumentError.new(Core::CallFilter::Default::Invalid % software.fullVersionName)
                    end
                end

                recipe = original.sub(/^([ \t]*class[ \t]+Target[ \t]*<[ \t]*)ISM::[A-Za-z:]+/) { |header| header.sub(constructor, "ISM::Software") }
            end

            plan.put(value: constructor)
            plan.put(value: software.filePath)
            plan.put(value: sourceEvidence(software: software))
            plan.put(value: extractionEvidence(software: software))
            plan.put(value: software.bootstrapReleases)
            plan.put(value: software.providerSelections)
            plan.put(value: software.providerFingerprint)
            plan.count(value: software.options.size)

            software.options.each do |option|
                plan.put(value: option.name)
                plan.put(value: option.active)
            end

            plan.put(value: software.selectedDependencies)
            plan.put(value: software.declarative?)

            unless software.declarative?
                plan.put(value: software.compilationGrants)
                plan.put(value: checksums)
                plan.put(value: Digest::SHA512.hexdigest(original))
                plan.put(value: recipe)
                plan.put(value: permissions)
            end
        rescue failure
            ISM::Error.propagate(failure)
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

            Core::Worker.verifyLauncher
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

                prepareSources(background: true)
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

            # Fingerprint the same core imports that the installation task loads.
            manifest = File.join("/", Path::LibraryDirectory, Filename::CoreLibraries)

            File.each_line(filename: manifest) do |line|
                apiDigest.update(line)
                source = Default::SourceImport.match(line)

                if source
                    path = File.join("/", Path::LibraryDirectory, source[1] + Default::SourceSuffix)
                    apiDigest.update(File.read(filename: path))
                end
            end

            apiDigest.update(Core::TaskProgram.manifest)

            compilerInputs = Core::Worker.compilerInputs

            apiDigest.update(Core::Worker.compilerIdentity(inputs: compilerInputs))
            apiDigest.update(Core::Worker::Default::Runtime)
            apiDigest.update(File.read(filename: Core::Worker::Default::Launcher))

            outputToken = Random::Secure.hex(16)
            verifyTaskCleanup(neededSoftwares)
            Core::Security.restrictInstallation

            plan = Core::InstallationPlan.new
            declarative = Set(Int32).new

            plan.put(value: Core::TaskProgram.manifest)
            plan.put(value: Colorize.enabled?)
            plan.put(value: Core::Terminal.supportsAnimation)
            plan.put(value: outputToken)
            plan.put(value: @requestedSoftwares.map(&.fullVersionName))
            plan.put(value: @hostSettings.targetPath)
            plan.put(value: catalogueGeneration)
            plan.put(value: buildSettings.filesystemIsolation)
            plan.put(value: buildSettings.processIsolation)
            plan.put(value: buildSettings.resourceRestrictions)
            plan.put(value: buildSettings.systemCallFiltering)
            plan.put(value: buildSettings.individualCompilationPolicies)
            plan.put(value: buildSettings.individualArgumentRestrictions)
            plan.put(value: buildSettings.compilationMeasurement)
            plan.put(value: measurementBackend)
            plan.put(value: @versionReplacements)
            plan.count(value: @securityVersions.size)

            @securityVersions.each do |key, version|
                plan.put(value: key[0])
                plan.put(value: key[1])
                plan.put(value: key[2])
                plan.put(value: version)
            end

            plan.put(value: @securityAssessment.try(&.expected) || Hash(String, String).new)
            plan.put(value: compilerInputs.to_json)
            plan.put(value: apiDigest.hexfinal)
            plan.put(value: rebuild)
            plan.count(value: freshBuilds.size)

            freshBuilds.each do |name, pass|
                plan.put(value: name)
                plan.put(value: pass)
            end

            plan.count(value: neededSoftwares.size)

            neededSoftwares.each_with_index do |software, index|
                if software.declarative?
                    declarative << index
                end

                appendTarget(plan: plan, software: software)
            end

            sourceMap = Core::TaskSourceMap.new(directory: File.join("/", Path::LibraryDirectory))

            runInstallation(plan: plan, declarative: declarative, addFavourites: addFavourites, softwareList: neededSoftwares, outputToken: outputToken, sourceMap: sourceMap)
        rescue exception
            ISM::Error.report(exception)
        end

        private def superviseInstallation(enabled : Bool)
            Core::InstallationChildren.supervise(enabled: enabled)
            @supervisingInstallation = enabled
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def runInstallation(plan : Core::InstallationPlan, declarative : Set(Int32), addFavourites : Bool, softwareList : Array(Software::Information), outputToken : String, sourceMap : Core::TaskSourceMap)
            logPaths = softwareList.map do |software|
                directory = File.join(@hostSettings.targetPath, Path::LogsDirectory, software.port)
                createSystemDirectory(directory)
                File.join(directory, installationLogFilename(software: software))
            end

            process = streamInstallationTask(plan: plan, declarative: declarative, addFavourites: addFavourites, softwareList: softwareList, logPaths: logPaths, outputToken: outputToken, sourceMap: sourceMap)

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
                        if @sourceLock
                            advanceSources(plan: plan, index: index)
                        end

                        digests = sourceEvidence(software: software).values

                        @sourceProgress.waiting = true

                        begin
                            waitSources(required: digests)
                        ensure
                            @sourceProgress.waiting = false
                            @sourceProgress.clear
                        end

                        @sourceProgress.building = software.colouredFullVersionName

                        protection = digests.map { |digest| @sourceDone[digest] }.uniq.join(" + ")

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
                            metadata: !@sourceKeys.has_key?(software.fullVersionName), protection: protection.empty? ? Core::Security::Policy::Default::Skipped : protection,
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

        private def streamInstallationTask(plan : Core::InstallationPlan, declarative : Set(Int32), addFavourites : Bool, softwareList : Array(Software::Information), logPaths : Array(String), outputToken : String, sourceMap : Core::TaskSourceMap) : Process::Status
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

                        if @sourceLock
                            display.sourceProgress = @sourceProgress
                            advanceSources(plan: softwareList, index: 0)
                            launchSources
                            Fiber.yield
                        end

                        Core::TaskProgram.open(name: Core::TaskProgram::Default::Installation).close

                        if failure = @sourceFailure
                            raise failure
                        end

                        process = Core::TaskWorkspace.launchInstallation(stream: writer, control: child)
                        @sourceConsumer = process
                        writer.close

                        if failure = @sourceFailure
                            raise failure
                        end

                        result = Channel(Exception?).new(1)
                        fault = nil.as(Exception?)

                        spawn do
                            begin
                                plan.sendTo(socket: parent)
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
                            @sourceConsumer = nil

                            if @sourceLock
                                unless outcome.try(&.success?)
                                    @sourceTransfer.stop
                                end

                                finishSources
                            end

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
                        @sourceTransfer.stop
                        Core::InstallationChildren.stop
                    end
                ensure
                    releaseSources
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
