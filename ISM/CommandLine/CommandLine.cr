module ISM

    class CommandLine

        include Context

        getter options : Array(CommandLine::Option) = [] of CommandLine::Option

        # Uninstalls recorded paths that no retained package owns.
        # Example: a library shared with a retained package stays in place.
        def uninstallSoftwares(softwares : Array(Software::Information))
            packages = softwares.uniq { |software| software.fullVersionName }

            if packages.empty?
                return
            end

            unlockRequired = targetSystemInformation.handleChroot

            begin
                if unlockRequired
                    Core::Security.unlockSystemAccess(commandLine: self)
                end

                prepareKernelRemoval(packages)
                removalPlan = Core::Security.runAsSuperUser do
                    planUninstallPaths(packages: packages)
                end

                directories = Set(String).new

                packages.each_with_index do |software, index|
                    root = File.realpath(@hostSettings.targetPath)
                    removed = removalPlan[index].map { |path| "/" + path.lchop(root).lchop('/') }

                    Software::Publication.withdraw(software: software, removed: removed)
                    indexes, remaining = removed.partition { |path| path.matches?(Software::Publication::Default::Info) }

                    Software::Publication.collect(paths: indexes, removal: true)
                    Software::Publication.flush
                    uninstallRecordedSoftware(software: software, paths: removalPlan[index],
                                              directories: directories, index: index, total: packages.size)
                    Software::Publication.collect(paths: remaining, removal: true)

                    if index < packages.size - 1
                        ISM::Core::Notification.separator
                    end
                end

                Software::Publication.flush

                Core::Security.runAsSuperUser do
                    removeEmptyUninstallDirectories(directories: directories)
                end
            ensure
                if unlockRequired
                    Core::Security.lockSystemAccess(commandLine: self)
                end
            end

            rescue exception
                ISM::Error.report(exception)
        end

        private def retireResources(software, remaining)
            ShellRegistry.remove(software, remaining)
            software.accounts.reverse_each do |account|
                if remaining.any? { |item| item.accounts.any? { |other| other.key == account.key } }
                    next
                end
                account.remove(software)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Removes one package's files before deleting its installation record.
        # Example: a failed unlink leaves that package's record available for retry.
        private def uninstallRecordedSoftware(software : Software::Information, paths : Array(String),
                                             directories : Set(String), index : Int32, total : Int32)
            remaining = @installedSoftwares.reject { |item| item.fullVersionName == software.fullVersionName }
            retireResources(software, remaining)
            software.providedEnvironment.each do |variable|
                if variable.scope == Core::Environment::Declaration::System &&
                   environmentPreferences[variable.name]? == variable.expand(software: software)
                    raise ArgumentError.new(Core::Environment::Default::ProviderInUse % variable.name)
                end
            end
            ISM::Core::Notification.uninstall(software)
            updateUninstallationTerminalTitle(index: index, limit: total, port: software.port, name: software.name, version: software.version)
            ISM::Core::Notification.softwareUninstallationStarted(index: index, limit: total, port: software.port, name: software.name, version: software.version)

            Core::Security.runAsSuperUser do
                paths.each do |path|
                    if information = File.info?(path, follow_symlinks: false)
                        if information.directory?
                            directories << path
                        else
                            File.delete(path)
                        end
                    end
                end
            end

            updateInstalledRecords do
                Core::Security.runAsSuperUser do
                    Integrity.retire(software: software)
                    FileUtils.rm_r(File.dirname(software.installedFilePath))

                    if Dir.empty?(software.installedDirectoryPath)
                        Dir.delete(software.installedDirectoryPath)
                        root = File.dirname(software.installedDirectoryPath.chomp('/'))

                        if Dir.children(root) == [Filename::Information]
                            File.delete(File.join(root, Filename::Information))
                            Dir.delete(root)
                        end
                    end
                end
                @installedSoftwares.reject! { |installed| installed.fullVersionName == software.fullVersionName }

                @globalBuild = nil

                if software.providedEnvironment.any? { |variable| variable.scope == Core::Environment::Declaration::System }
                    refreshEnvironment
                end
                removeMembership(software.fullVersionName)
            end
            ISM::Core::Notification.softwareUninstallationCompleted(index: index, limit: total, port: software.port, name: software.name, version: software.version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Import the descriptor and payload together. Never replace an existing local pair.
        def addPatch(path : String, software : Software::Information)
            PatchInformation.checkSource(software: software)
            patch = PatchInformation.patchPath(path: path)
            entry = PatchInformation::Entry.new(path: patch, local: true)
            entry.information.validateLocalAdvisories(software: software, settings: @hostSettings)
            entries = PatchInformation.entries(software: software)
            entries << entry
            PatchInformation.ordered(entries: entries)

            directory = PatchInformation.localDirectory(software: software)
            Dir.mkdir_p(directory)
            prefix = File.join(directory, entry.information.id)
            descriptor = "#{prefix}.inf"
            payload = "#{prefix}.patch"

            publishPatchFile(path: descriptor, content: entry.descriptor)

            begin
                publishPatchFile(path: payload, content: entry.content)
            rescue exception
                File.delete?(descriptor)
                raise exception
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A hard link publishes the completed temporary file only if its name is free.
        private def publishPatchFile(path : String, content : String)
            temporary = File.tempfile("patch-", nil, dir: File.dirname(path))

            begin
                temporary << content
                temporary.close
                File.link(temporary.path, path)
            ensure
                temporary.close
                File.delete?(temporary.path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Delete only the selected version’s local pair and reject dangling prerequisites.
        def deletePatch(patchName : String, software : Software::Information)
            name = PatchInformation.patchPath(path: patchName)

            if File.basename(name) != name
                raise ArgumentError.new(PatchInformation::Default::InvalidName % name.inspect)
            end

            id = name.chomp(PatchInformation::Default::PatchExtension)
            directory = PatchInformation.localDirectory(software: software)
            entries = PatchInformation.entries(software: software)
            previousSize = entries.size

            entries.reject! { |entry| entry.local && entry.information.id == id }
            if entries.size == previousSize
                raise ArgumentError.new(PatchInformation::Default::NotFound % name)
            end

            PatchInformation.ordered(entries: entries)
            payload = File.join(directory, name)
            descriptor = File.join(directory, "#{id}.inf")
            temporary = File.tempname("patch-", dir: directory)
            File.rename(payload, temporary)

            begin
                File.delete(descriptor)
            rescue exception
                File.rename(temporary, payload)
                raise exception
            end

            File.delete(temporary)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Rebuilds after an install batch when its requirements are absent from the installed kernel.
        # Example: a package requiring CONFIG_USB triggers one build when USB is disabled.
        def rebuildKernelForInstalledRequirements
            if !@hostSettings.autoBuildKernel || !kernelIsSelected
                return
            end

            puts
            Core::Notification.runningProcess(Core::Notification::Default::CheckingKernel)
            image = File.join(@hostSettings.targetPath, "boot", "vmlinuz-#{publishedRelease}")

            if !kernelInstallationPresent?(image: image)
                return
            end

            loadNeededKernelOptions
            targets, exact = kernelRequirements
            imageAvailable = File.file?(image) && File.size(image) > 0

            if !imageAvailable
                Core::Notification.kernelResolutionMessage(message: Default::KernelImageUnavailable % image)
            end

            installed = recoverKernelConfiguration(image: image, imageAvailable: imageAvailable)
            sourcesAvailable = File.file?(File.join(kernelSourcesPath, "Kconfig"))

            if installed && imageAvailable
                unmet = KernelConfiguration.unmetRequirements(config: installed, targets: targets, exact: exact)

                if unmet.empty?
                    return
                end

                if !sourcesAvailable
                    raise IO::Error.new(Default::KernelSourcesAreMissingUnmetRequirementsText % unmet.join("; "))
                end
            end

            if !sourcesAvailable
                raise IO::Error.new(Default::KernelRecoverySourcesMissing % {mainKernelVersion, kernelSourcesPath})
            end

            architecture = kernelConfigurationArchitecture
            catalog = KernelOptionCatalog.new(root: kernelSourcesPath, architecture: architecture)

            if installed && imageAvailable
                if installedKernelRequirementsMet?(catalog: catalog, targets: targets, exact: exact,
                                                   architecture: architecture, configuration: installed)
                    return
                end
            end

            baseline = kernelRebuildBaseline(installed: installed, imageAvailable: imageAvailable)

            if baseline.nil?
                Core::Notification.kernelResolutionMessage(message: Default::KernelRecoveryDeferred)
                return
            end

            configPath = stageKernelConfiguration(configuration: baseline)

            begin
                configuration, replacements = resolveKernelConfigurationWithExploration(
                    configPath: configPath,
                    targets: targets,
                    exact: exact,
                    preference: kernelBuildPreference,
                    catalog: catalog
                )

                cleanKernelSources
                installKernelConfiguration(configuration: configuration)
                saveKernelReplacements(replacements: replacements)
                Core::Notification.kernelResolutionStatus(solved: true)
                buildKernel
                installKernel
            ensure
                removeTemporaryKernelConfig(configPath: configPath)
            end

            rescue failure : KernelConfiguration::ResolutionFailure
                Core::Notification.kernelResolutionStatus(solved: false)
                exitProgram(code: ISM::Core::ExitCode::KernelConfigurationFailure)
            rescue exception
                Core::Notification.kernelResolutionStatus(solved: false)
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "rebuildKernelForInstalledRequirements",
                                errorTitle: ISM::CommandLine::Default::KernelRebuildFailedText,
                                error: ISM::CommandLine::Default::InstalledKernelRequirementsFailure,
                                exception: exception, kernelSymbols: true)
        end

        # A selected source tree alone does not mean this release was installed.
        # For example, System.map can survive deletion of both boot files.
        private def kernelInstallationPresent?(image : String) : Bool
            systemMap = File.join(@hostSettings.targetPath, "boot", "System.map-#{publishedRelease}")
            modules = File.join(@hostSettings.targetPath, "lib", "modules", publishedRelease)
            return File.file?(image) || File.file?(installedKernelConfigPath) || File.file?(systemMap) || Dir.exists?(modules)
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

                setting = Default::KernelSettingLine.match(line)

                if setting
                    assigned = true
                elsif line.starts_with?("# CONFIG_")
                    if Default::KernelSettingLine.matches?(line.lchop("# "))
                        next
                    end

                    setting = Default::KernelDisabledLine.match(line)
                elsif line.starts_with?("#")
                    header = Default::KernelReleaseLine.match(line)

                    if installed && header && header[1] != publishedRelease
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

        # Read once so verification and the solver see exactly the same bytes.
        private def kernelConfigurationFromFile(path : String, installed : Bool) : String?
            if !File.file?(path)
                return nil
            end

            configuration = KernelDependencySolver.readKernelConfiguration(configPath: path)

            if usableKernelConfiguration?(configuration: configuration, installed: installed)
                return configuration
            end

            return nil
        rescue exception : IO::Error
            Core::Notification.kernelResolutionMessage(message: Default::KernelRecoveryReadFailure % path)
            return nil
        end

        # Capture the Linux extractor or gzip output as the current user, without a shell command string.
        # A kernel built without IKCONFIG normally yields no configuration.
        private def extractKernelConfiguration(executable : String, arguments : Array(String)) : String?
            output = IO::Memory.new
            process = hostTool(executable: executable, arguments: arguments, path: "/",
                                       input: IO::Memory.new, quiet: true, capture: output)

            if process.success?
                configuration = output.to_s

                if usableKernelConfiguration?(configuration: configuration, installed: true)
                    return configuration
                end
            end

            return nil
        rescue exception : IO::Error
            Core::Notification.kernelResolutionMessage(message: Default::KernelRecoveryReadFailure % arguments.last)
            return nil
        end

        # Never use the host kernel as evidence about a separate installation.
        private def runningKernelMatches? : Bool
            if @hostSettings.targetPath != "/" || !File.file?("/proc/config.gz")
                return false
            end

            return File.read("/proc/sys/kernel/osrelease").strip == publishedRelease
        rescue exception : IO::Error
            return false
        end

        # Only installed or matching running configurations can avoid a rebuild.
        private def recoverKernelConfiguration(image : String, imageAvailable : Bool) : String?
            saved = kernelConfigurationFromFile(path: installedKernelConfigPath, installed: true)

            if saved
                return saved
            end

            Core::Notification.kernelResolutionMessage(message: Default::KernelConfigurationUnavailable % {mainKernelVersion, installedKernelConfigPath})
            Core::Notification.runningSubProcess(message: Default::KernelRecoverySearch)
            extractor = File.join(kernelSourcesPath, "scripts", "extract-ikconfig")

            if imageAvailable && File.file?(extractor)
                embedded = extractKernelConfiguration(executable: "/bin/sh", arguments: [extractor, image])

                if embedded
                    Core::Notification.runningSubProcess(message: Default::KernelRecoveredImage % image)
                    return embedded
                end
            end

            if runningKernelMatches?
                running = extractKernelConfiguration(executable: "/usr/bin/gzip", arguments: ["-dc", "/proc/config.gz"])

                if running
                    Core::Notification.runningSubProcess(message: Default::KernelRecoveredRunning)
                    return running
                end
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Nil means declined. Only an explicitly approved default starts with an empty candidate.
        # A missing image always needs a build, even if every requested symbol is enabled.
        private def kernelRebuildBaseline(installed : String?, imageAvailable : Bool) : String?
            if installed
                if imageAvailable || kernelResolutionAgreement(event: Core::InstallationOutput::Default::KernelImageEvent,
                                                              question: Core::Notification::Default::KernelImageQuestion)
                    return installed
                end

                return nil
            end

            source = kernelConfigurationFromFile(path: kernelConfigPath, installed: false)

            if source
                Core::Notification.kernelResolutionMessage(message: Default::KernelRecoverySource % kernelConfigPath)
                if kernelResolutionAgreement(event: Core::InstallationOutput::Default::KernelSourceEvent,
                                             question: Core::Notification::Default::KernelSourceQuestion)
                    return source
                end

                return nil
            end

            Core::Notification.kernelResolutionMessage(message: Default::KernelRecoveryDefaults)
            if kernelResolutionAgreement(event: Core::InstallationOutput::Default::KernelDefaultsEvent,
                                         question: Core::Notification::Default::KernelDefaultsQuestion)
                return String.new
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

        # Applies a single user choice only after Kconfig verifies all required settings.
        # Example: disabling USB is refused when an installed software needs a USB driver.
        def changeKernelConfigurationOption(symbol : String, enabled : Bool) : Bool
            value : String? = enabled ? nil : "n"
            name = KernelConfiguration.symbolName(symbol: symbol)
            catalog = kernelOptionChangeCatalog(name: name)
            value = kernelOptionChangeValue(catalog: catalog, name: name, enabled: enabled)
            path = createTemporaryKernelConfig(baselinePath: kernelOptionChangeBaselinePath)

            begin
                baseline = readKernelBaseline(configPath: path)
                candidate = KernelConfiguration.applySettings(config: baseline, changes: {name => value})
                configuration = normalizeKernelConfiguration(configPath: path, configuration: candidate)
                checkKernelOptionChange(catalog: catalog, configuration: configuration, name: name, value: value)
                installKernelConfiguration(configuration: configuration)
            ensure
                removeTemporaryKernelConfig(configPath: path)
            end

            Core::Notification.kernelOptionChangeStatus(symbol: name, value: value, enabled: enabled, saved: true)
            return true
        rescue failure : KernelConfiguration::ResolutionFailure
            Core::Notification.kernelOptionChangeStatus(symbol: symbol, value: value, enabled: enabled, saved: false)
            showKernelResolutionReason(failure: failure)
            failure.details.each do |detail|
                Core::Notification.kernelResolutionMessage(message: detail)
            end
            return false
        rescue exception
            Core::Notification.kernelOptionChangeStatus(symbol: symbol, value: value, enabled: enabled, saved: false)
            reason = Default::KernelResolutionReasonText % {exception.message}
            Core::Notification.kernelResolutionMessage(message: Core::Notification.colourReasonLabels(text: reason))
            return false
        end

        # Prompts for a build mode or value when the option requires a user choice.
        # Example: enabling a Boolean always requests y, while disabling always requests n.
        private def kernelOptionChangeValue(catalog : KernelOptionCatalog, name : String, enabled : Bool) : String
            valueKind = catalog.editableValueKind(name: name)

            if valueKind
                if !enabled
                    raise ArgumentError.new(Default::KernelOptionChangeCannotDisableValueText % {name})
                end
                return readKernelOptionValue(name: name, kind: valueKind)
            end

            if !enabled
                return "n"
            end

            if !catalog.modular?(name: name)
                return "y"
            end

            if Core::Terminal.isInteractive && STDIN.tty?
                current, colour = Core::Display.kernelValue(catalog, name, savedKernelOptionValues)
                puts
                Core::Display.field("Symbol", "CONFIG_#{name}", Core::Colour::Default::Purple)
                Core::Display.field("Description", catalog.searchDescription(name: name), Core::Colour::Default::Green)
                Core::Display.field("Current", {"y" => "Built in", "n" => "Disabled", "m" => "Module"}[current]? || current, colour)
            end

            value = Core::Notification.kernelOptionEnableMode

            if !value
                raise ArgumentError.new(Default::KernelOptionChangeCancelledText)
            end

            return value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Re-prompts on invalid numeric input. Kconfig checks the allowed range later.
        private def readKernelOptionValue(name : String, kind : KernelOptionCatalog::Default::ValueKind) : String
            if !STDIN.tty? || !STDOUT.tty?
                raise ArgumentError.new(Default::KernelOptionChangeValueRequiresTerminalText % {name})
            end

            prompt = case kind
                     when .integer?
                         Core::Notification::Default::KernelIntegerValuePrompt
                     when .hexadecimal?
                         Core::Notification::Default::KernelHexadecimalValuePrompt
                     else
                         Core::Notification::Default::KernelStringValuePrompt
                     end

            loop do
                answer = Core::Notification.readKernelOptionValue(prompt: prompt)

                if !answer
                    raise ArgumentError.new(Default::KernelOptionChangeValueCancelledText % {name})
                end

                case kind
                when .integer?
                    value = KernelConfiguration.kernelInteger(value: answer.strip)
                    guidance = Default::KernelOptionChangeInvalidIntegerText
                when .hexadecimal?
                    value = KernelConfiguration.kernelHexadecimal(value: answer.strip)
                    guidance = Default::KernelOptionChangeInvalidHexadecimalText
                else
                    return KernelConfiguration.quoteKernelString(name: name, value: answer)
                end

                if value
                    return value
                end

                Core::Notification.kernelResolutionMessage(message: guidance % {name})
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks that the selected kernel exposes the requested option.
        private def kernelOptionChangeCatalog(name : String) : KernelOptionCatalog
            if !kernelIsSelected
                raise ArgumentError.new(Default::KernelOptionChangeNoKernelText)
            end

            catalog = selectedKernelOptionCatalog
            architecture = kernelConfigurationArchitecture

            if !catalog.definitions.has_key?(name)
                raise ArgumentError.new(Default::KernelOptionChangeMissingSymbolText % {name, architecture})
            end

            if !catalog.editableSymbol?(name: name) && !catalog.editableValueKind(name: name)
                raise ArgumentError.new(Default::KernelOptionChangeNotEditableText % {name})
            end

            return catalog
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Loads the selected architecture's Kconfig declarations without reading or writing .config.
        def selectedKernelOptionCatalog : KernelOptionCatalog
            path = File.join(kernelSourcesPath, "Kconfig")

            if !File.file?(path)
                raise IO::Error.new(Default::KernelConfigurationSourcesMissingText % {path})
            end

            return KernelOptionCatalog.new(root: kernelSourcesPath, architecture: kernelConfigurationArchitecture)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads the values of the selected source or installed configuration without creating one.
        def savedKernelOptionValues : Hash(String, String)?
            path = kernelOptionChangeBaselinePath

            if !File.file?(path) || File.size(path) == 0
                return nil
            end

            return KernelConfiguration.configValues(config: KernelDependencySolver.readKernelConfiguration(configPath: path))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Uses the source configuration first, then the configuration of the installed kernel.
        # When neither exists the temporary configuration is seeded by defconfig.
        private def kernelOptionChangeBaselinePath : String
            path = kernelConfigPath

            if File.file?(path) && File.size(path) > 0
                return path
            end

            return installedKernelConfigPath
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks the normalized candidate, including changes Kconfig made to dependent symbols.
        private def checkKernelOptionChange(catalog : KernelOptionCatalog, configuration : String, name : String, value : String)
            softwares = kernelRequirementPackages
            targets, exact = KernelConfiguration.requirements(packages: softwares, recorded: @neededKernelOptions, security: securityKernelRequirements(settings: @hostSettings.targetSettings))
            replacements = loadKernelReplacements
            used = Hash(String, String).new
            originalNames = targets.keys | exact.keys
            targets, exact = KernelConfiguration.resolveRequirements(catalog: catalog, targets: targets, exact: exact,
                architecture: kernelConfigurationArchitecture, packages: softwares, recorded: @neededKernelOptions, replacements: replacements, used: used)
            Core::Notification.usedKernelReplacements(used)

            unmet = KernelConfiguration.unmetSettings(config: configuration, targets: targets, exact: exact)

            if !unmet.empty?
                details = kernelOptionBlockedRequirements(catalog: catalog, unmet: unmet, originalNames: originalNames,
                                                          replacements: replacements, softwares: softwares)
                raise KernelConfiguration::ResolutionFailure.new(kind: KernelConfiguration::Default::FailureKind::UnmetRequirements,
                    message: Default::KernelOptionChangeBlocksRequirementsText % {name}, details: details)
            end

            values = KernelConfiguration.configValues(config: configuration)
            actual = values[name]? || "n"

            if value == "m" && actual != "m" && catalog.definitions.has_key?("MODULES") && values["MODULES"]? != "y"
                raise ArgumentError.new(Default::KernelOptionChangeModulesDisabledText % {name})
            end

            if !KernelConfiguration.sameConfigValue?(expected: value, observed: actual)
                message = KernelConfiguration::Default::KernelValueMismatch % {name, value}
                details = kernelConstraintDetails(catalog: catalog, symbols: [name], exact: exact)
                raise KernelConfiguration::ResolutionFailure.new(kind: KernelConfiguration::Default::FailureKind::UnmetRequirements,
                    message: message, details: details)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Includes the original requirement so the diagnostic can identify its software after migration.
        private def kernelOptionBlockedRequirements(catalog : KernelOptionCatalog, unmet : Hash(String, String), originalNames : Array(String),
                                                    replacements : Hash(String, String), softwares : Array(Software::Information)) : Array(String)
            details = Array(String).new

            unmet.each do |symbol, reason|
                details << reason
                originalNames.each do |original|
                    if original == symbol || KernelConfiguration.replacementFor(catalog: catalog, name: original, replacements: replacements) == symbol
                        details << KernelConfiguration.requirementReference(name: original, packages: softwares, recorded: @neededKernelOptions)
                    end
                end
            end

            return details
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
