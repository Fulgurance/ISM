module ISM

    class CommandLine

        module Default
            module CommandFile
                CloseOnExec = 1_u32
                AllowSealing = 2_u32
                AddSeals = 1033
                SealWriteGrowShrinkAndSeals = 15
                Shell = "/bin/bash"
                Chroot = {"/usr/sbin/chroot", "/usr/bin/chroot"}
            end

            module PreferenceText
                Redacted = "Build command omitted because it contains software build variables."
                Blocked = "Installation blocked by the software blacklist for %s."
                Missing = "Use an unambiguous software name or version, for example @ProgrammingLanguages-Main:Python. Received %s."
                Empty = "The software blacklist is empty."
                Saved = "Saved software settings for %s."
                Environment = "Build environment for %s before installer overrides"
                Target = "target"
                General = "software"
                Release = "version"
            end

            enum InstallationType : UInt8
                New = 0
                Reinstallation = 1
                Upgrade = 2
                Downgrade = 3
                AdditionalVersion = 4
            end

            FinalInstallationPass = "Final"
            InvalidReplacement = "Cannot replace %s with %s in this installation plan."
            InvalidVersionSelection = "Select one of the listed installation choices."
            MissingReplacementRecord = "Cannot finish the replacement because the installation record for %s is missing."
            LibraryReplacementConflict = "Cannot overwrite %s while the previous library is required for rebuilding."
            SharedLibraryPath = /\.so(?:\.|$)/

            InstalledRemovalNoMatch = "No installed software matches %s."
            InstalledRemovalAmbiguous = "%s matches multiple installed versions: %s. Specify the port and version."
            InstalledRemovalRequired = "%s still requires %s. Removing the selected software would leave it unmet."
            InstalledRemovalMissingDependency = "%s requires %s, but the installed records do not contain a matching version and options."
            InstalledRemovalMissingChoice = "%s has no saved dependency choice for %s."
            InstalledRemovalMissingFavourite = "The installed record for request %s is missing."
            InstalledRemovalConfiguredComponent = "%s is a configured system component and cannot be removed."
            InstalledRemovalNoRoots = "No explicit requests or configured system components are available to calculate cleanup."


            FailedToLoadSettingsFilesFromText = "Failed to load settings files from %s"
            ExecutionFailureTitle = "Execution failure"
            InvalidBuildWorkspaceText = "Invalid build workspace path %s."
            InvalidInstalledPathText = "Invalid installed path: %s"
            InstalledPathIsOutsideTheTargetRootText = "Installed path is outside the target root: %s"
            OptionSelectionCycle = "The option requirements cannot be resolved because the same selections keep recurring."
            KernelSourcesAreMissingUnmetRequirementsText = "Kernel sources are missing. Unmet requirements: %s"
            KernelSettingLine = /\ACONFIG_([A-Za-z0-9_]+)=(?:[ymn]|-?[0-9]+|0[xX][0-9a-fA-F]+|"(?:[^"\\]|\\.)*")\z/
            KernelDisabledLine = /\A# CONFIG_([A-Za-z0-9_]+) is not set\z/
            KernelReleaseLine = /\A# Linux\/\S+ (\S+) Kernel Configuration\z/
            KernelConfigurationUnavailable = "The installed configuration for Linux %s is missing or invalid at %s."
            KernelImageUnavailable = "The kernel image is missing or empty at %s."
            KernelRecoverySearch = "Searching for an existing kernel configuration"
            KernelRecoveredImage = "Checking the configuration embedded in %s"
            KernelRecoveredRunning = "Checking the running kernel configuration from /proc/config.gz"
            KernelRecoverySource = "Found a configuration in the kernel sources at %s. It may contain unbuilt changes."
            KernelRecoveryDefaults = "No usable configuration was found. Kernel defaults may omit hardware support or personal settings."
            KernelRecoveryDeferred = "Kernel rebuild deferred. The installed software requirements may remain unmet."
            KernelRecoverySourcesMissing = "Cannot rebuild Linux %s. Install the matching kernel sources at %s."
            KernelRecoveryReadFailure = "Could not read the configuration from %s."
            KernelRebuildFailedText = "Kernel rebuild failed"
            InstalledKernelRequirementsFailure = "Could not apply kernel options required by the installed packages"
            KernelConfigurationOperationFailedText = "Could not complete kernel configuration"
            SelectedKconfigCouldNotSatisfyText = "Selected Kconfig could not satisfy: %s"
            KernelResolutionReasonText = "Reason: %s"
            KernelConflictAdviceText = "Review the listed software requirements and saved options. Choose compatible values before retrying. ISM kept every requirement."
            KernelMissingSymbolAdviceText = "Check the recipe and the selected kernel version and architecture. Use a kernel that defines the symbol, or update the recipe once you have confirmed a replacement."
            KernelMigrationAdviceText = "Check the kernel's migration rules and update the requesting recipe or saved option once you have confirmed the replacement."
            KernelKconfigConstraintText = "CONFIG_%s prompt conditions: %s"
            KernelKconfigCannotModuleText = "CONFIG_%s does not accept module mode in the selected Kconfig. Review the saved m requirement."
            KernelKconfigHiddenText = "CONFIG_%s has no writable Boolean or tristate prompt in the ISM catalog. Inspect its Kconfig defaults, selectors, or value constraints."
            KernelSolverLimitationText = "ISM could not evaluate the Kconfig dependency search: %s"
            KernelSymbolNotEditableText = "Enter a Boolean or tristate CONFIG_ symbol from the selected kernel."
            KernelEditConflictsText = "The requested change to CONFIG_%s conflicts with a required setting."
            KernelInvalidReplacementNumberText = "Type one of the numbers in the list."
            KernelReplacementForText = "Choose a replacement for CONFIG_%s in the selected kernel."
            KernelReplacementRecordedText = "Recorded CONFIG_%s as the replacement for CONFIG_%s."
            KernelReplacementSettingsFilename = "kernel-symbol-replacements.inf"
            KernelReplacementSettingsFailureText = "Could not access kernel symbol replacements at %s: %s"
            KernelConfigurationPublishFailedText = "Could not write the validated kernel configuration to %s: %s"
            KernelConfigurationSourcesMissingText = "The kernel source tree is missing Kconfig: %s"
            KernelOptionChangeNoKernelText = "Select a kernel before changing its configuration."
            KernelOptionChangeMissingSymbolText = "CONFIG_%s is absent from the selected kernel for %s."
            KernelOptionChangeNotEditableText = "CONFIG_%s is not an editable option."
            KernelOptionChangeCannotDisableValueText = "CONFIG_%s takes a value. Use the enable command to set it."
            KernelOptionChangeValueRequiresTerminalText = "Setting a value for CONFIG_%s requires an interactive terminal."
            KernelOptionChangeValueCancelledText = "No value was entered for CONFIG_%s."
            KernelOptionChangeInvalidIntegerText = "Enter a valid decimal integer for CONFIG_%s."
            KernelOptionChangeInvalidHexadecimalText = "Enter a valid hexadecimal value for CONFIG_%s."
            KernelOptionChangeCancelledText = "No kernel build mode was selected."
            KernelOptionChangeModulesDisabledText = "Enable CONFIG_MODULES before setting CONFIG_%s to module."
            KernelOptionChangeBlocksRequirementsText = "Changing CONFIG_%s would leave kernel requirements unsatisfied."
            KernelOptionFileReadFailureText = "Could not read saved kernel option %s: %s"
            KernelConfigurationTargetFailedText = "Kernel configuration target %s failed (exit status %s)"
            InvalidKernelTargetArchitectureText = "Invalid kernel target architecture: %s"
            KernelPathIsOutsideTheTargetRootText = "Kernel path is outside the target root: %s"
            InstallationStepFailureMessage = "The %s step failed for %s"
            InstallationTaskFailureTitle = "Installation task failed"

            PendingInstallationFilename = /\A[0-9a-f]{64}\z/
            PendingInstallationTemporaryPrefix = ".installation-"
            InstalledRecordTemporaryPrefix = ".ism-information-"

            Title = "Ingenius System Manager"
            Name = "ism"
            SystemCallErrorNotificationHelp = "#{Default::Name.capitalize} reported this error because the script could not run a system command successfully. Either the script or the command may need to be fixed."
            CompilationWaitingText = "Building the installer"
            CalculationWaitingText = "Checking requirements"
            SynchronizationWaitingText = "Refreshing the catalogue"
            SynchronizationWorkerLimit = 4
            CodependencyExtensionText = "Codependency"
            Separator = ">>>"
            NoOptionText = "no option"
            YesReplyOption = "yes"
            NoReplyOption = "no"
            YesShortReplyOption = "y"
            NoShortReplyOption = "n"
            InstallingText = "Installing"
            UninstallingText = "Uninstalling"
        end

        getter systemInformation : CommandLine::SystemInformation
        property requestedSoftwares : Array(Software::Information)
        @neededKernelOptions : Array(ISM::NeededKernelOption)
        @pendingReplacements = Hash(String, String).new
        property libraryInspectionIncomplete = false
        @libraryDirectoriesLoaded = false
        getter libraryRestarts = Core::LibraryRestarts.new
        getter libraryProviders = Core::LibraryProviders.new
        getter retiringLibraries = Hash(String, String).new
        getter versionReplacements = Hash(String, String).new
        setter softwarePlannedForInstallation : Array(Software::Information)
        getter options : Array(CommandLine::Option)
        property installationManager : Core::TaskChannel?
        property systemAccessNeedsRestore : Bool = false
        getter readOnly : Bool = false
        getter settings : CommandLine::Settings
        @availableKernels : Array(ISM::AvailableKernel)
        getter softwares : Array(ISM::AvailableSoftware)
        getter installedSoftwares : Array(Software::Information)
        getter ports : Array(ISM::Port)
        @mirrors : Array(ISM::Mirror)
        getter mirrorsSettings : CommandLine::MirrorsSettings
        @favouriteGroups : Array(ISM::FavouriteGroup)
        getter totalInstalledDirectoryNumber : UInt128
        getter totalInstalledSymlinkNumber : UInt128
        getter totalInstalledFileNumber : UInt128
        getter totalInstalledSize : UInt128

        @calculationStartingTime : Time::Instant?
        @installationDisplay : Core::InstallationOutput?
        @taskCleanup : Proc(Nil)?
        @supervisingInstallation = false
        @shutdownSignal : Signal?
        @temporaryKernelConfigs = Set(String).new
        @calculationTerminal : Bool
        @softwareCalculation : Core::SoftwareCalculationOutput?
        @pendingSoftwareInstallations = Set(String).new

        def initialize(@options : Array(CommandLine::Option))
            @systemInformation = CommandLine::SystemInformation.new
            @requestedSoftwares = Array(Software::Information).new
            @neededKernelOptions = Array(ISM::NeededKernelOption).new
            @softwarePlannedForInstallation = Array(Software::Information).new
            @calculationStartingTime = nil
            @frameIndex = 0
            @calculationTitle = ""
            @calculationFrameVisible = false
            @calculationTerminal = Core::Terminal.supportsAnimation

            if Core::Terminal::Default::Limited
                Colorize.enabled = false
            end

            @settings = CommandLine::Settings.new
            @availableKernels = Array(ISM::AvailableKernel).new
            @softwares = Array(ISM::AvailableSoftware).new
            @installedSoftwares = Array(Software::Information).new
            @ports = Array(ISM::Port).new
            @mirrors = Array(ISM::Mirror).new
            @mirrorsSettings = CommandLine::MirrorsSettings.new
            @favouriteGroups = Array(ISM::FavouriteGroup).new
            @initialTerminalTitle = String.new
            @unavailableDependencySignals = Array(Array(Software::Information)).new
            @totalInstalledDirectoryNumber = UInt128.new(0)
            @totalInstalledSymlinkNumber = UInt128.new(0)
            @totalInstalledFileNumber = UInt128.new(0)
            @totalInstalledSize = UInt128.new(0)
        end

        #This function ensure that the generated directory is owned by ism user:group
        def createSystemDirectory(path : String)
            Core::Security.runAsSuperUser {
                if !Dir.exists?(path)
                    Dir.mkdir_p(path)
                end

                #Special case: if we are doing cross compilation, we need to set all files and dirs as normal user/group
                if File.exists?(targetSystemInformationFilePath) && !targetSystemInformation.handleChroot && @settings.rootPath != "/" || !File.exists?(targetSystemInformationFilePath) && @settings.rootPath != "/"
                    splitPath = path.gsub(@settings.rootPath,"").split("/").reject { |entry| entry.empty?}

                    targetedPath = @settings.rootPath

                    splitPath.each do |dir|
                        targetedPath = "#{targetedPath}/#{dir}"

                        Core::Security.changeFileOwner( path: targetedPath,
                                                        user: Default::Name,
                                                        group: Default::Name)
                    end
                else
                    Core::Security.changeFileOwner( path: path,
                                                    user: Default::Name,
                                                    group: Default::Name)
                end
            }

            rescue exception
                ISM::Error.report(exception,
                                  message: ISM::Error::Default::CreateSystemDirectoryFailure % path)
        end

        def loadSettingsFiles
            settingsPath = "#{@settings.rootPath}#{Path::SettingsDirectory}"

            createSystemDirectory(settingsPath)

            @settings = CommandLine::Settings.loadConfiguration
            @mirrorsSettings = CommandLine::MirrorsSettings.loadConfiguration

            rescue exception
                ISM::Error.report(exception,
                                  message: (ISM::CommandLine::Default::FailedToLoadSettingsFilesFromText % {settingsPath}))
        end

        def loadSystemInformationFile
            systemInformationPath = "#{@settings.rootPath}#{Path::SettingsDirectory}"

            createSystemDirectory(systemInformationPath)

            @systemInformation = CommandLine::SystemInformation.loadConfiguration

            rescue exception
                ISM::Error.report(exception,
                                  message: ISM::Error::Default::LoadSystemInformationFileFailure % systemInformationPath)
        end

        def loadBaseDirectories
            pathList = ["#{@settings.rootPath}#{Path::TemporaryDirectory}",
                        "#{@settings.rootPath}#{Path::LogsDirectory}",
                        "#{@settings.rootPath}#{Path::NeededKernelOptionsDirectory}",
                        "#{@settings.rootPath}#{Path::KernelOptionsDirectory}",
                        "#{@settings.rootPath}#{Path::SoftwaresDirectory}",
                        "#{@settings.rootPath}#{Path::PortsDirectory}",
                        "#{@settings.rootPath}#{Path::KeyringDirectory}",
                        "#{@settings.rootPath}#{Path::MirrorsDirectory}",
                        "#{@settings.rootPath}#{Path::PlanDirectory}",
                        "#{@settings.rootPath}#{Path::InstallationCheckpointsDirectory}",
                        "#{@settings.rootPath}#{Path::InstalledSoftwaresDirectory}"]

            pathList.each do |path|
                if !Dir.exists?(path)
                    createSystemDirectory(path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def loadNeededKernelOptions
            path = "#{@settings.rootPath}#{Path::NeededKernelOptionsDirectory}"

            neededKernelOptions = Dir.children(path).select { |filename| filename.ends_with?(".inf") }

            @neededKernelOptions.clear

            neededKernelOptions.each do |option|

                @neededKernelOptions << readSavedKernelOption(path: File.join(path, option))

            end

            rescue exception
                ISM::Error.report(exception,
                                  message: ISM::Error::Default::LoadNeededKernelOptionFilesFailure % path)
        end

        # Reports malformed saved options with their file path instead of using an empty option.
        private def readSavedKernelOption(path : String) : NeededKernelOption
            return NeededKernelOption.readData(path)
        rescue exception
            raise IO::Error.new(Default::KernelOptionFileReadFailureText % {path, exception.message})
        end

        private def loadKernelOptionDatabase
            path = "#{@settings.rootPath}#{Path::KernelOptionsDirectory}"

            kernelDirectories = Dir.children(path)

            kernelDirectories.each do |kernelDirectory|

                kernelOptionFiles = Dir.children("#{path}/#{kernelDirectory}")

                availableKernel = ISM::AvailableKernel.new(kernelDirectory)

                kernelOptionFiles.each do |kernelOptionFile|
                    unless kernelOptionFile.ends_with?(".inf")
                        next
                    end
                    availableKernel.options << ISM::KernelOption.loadConfiguration("#{path}/#{kernelDirectory}/#{kernelOptionFile}")
                end

                @availableKernels << availableKernel

            end

            rescue exception
                ISM::Error.report(exception,
                                  message: ISM::Error::Default::LoadKernelOptionDatabaseFailure % path)
        end

        private def loadSoftware(port : String, name : String, version : String, data : CatalogueData, stamp) : Software::Information
            path = "#{@settings.rootPath}#{Path::SoftwaresDirectory}#{port}/#{name}/#{version}/#{Filename::Information}"
            software = data.fetch(path, stamp) { Software::Information.loadConfiguration(path) }

            path = software.settingsFilePath

            if File.exists?(path)
                choices = Software::Settings.load(path: path)
                choices.apply(software: software)
            end

            return software

            rescue exception
                ISM::Error.softwareLoadFailure("@#{port}:#{name}-#{version}", path || Filename::Information, exception)
        end

        @catalogueIndex = Hash(String, AvailableSoftware).new
        @releaseIndex = Hash(String, Tuple(AvailableSoftware, Int32)).new
        @shortNames = Hash(String, Array(String)).new
        @catalogueChanged = false

        # A command can write several settings before the next lookup.
        def invalidateSoftwareSettings
            @preferences.clear
            @blacklistSelections.clear
            unless @softwares.empty?
                @catalogueChanged = true
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def refreshSoftwareDatabase
            if @catalogueChanged
                loadSoftwareDatabase
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def indexSoftware(available : AvailableSoftware)
            name = available.fullName
            @catalogueIndex[name.downcase] ||= available
            (@shortNames[available.name.downcase] ||= [] of String) << name

            available.versions.each_with_index do |release, index|
                full = release.fullVersionName
                key = full.downcase
                @catalogueIndex[release.fullName.downcase] ||= available
                owner = @catalogueIndex[key] ||= available

                if owner.same?(available)
                    @releaseIndex[key] ||= {available, index}
                end
                (@shortNames[release.versionName.downcase] ||= [] of String) << full
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        @dependencyGraph : Software::DependencyGraph::Plan?

        # Only non-component identities validated during an earlier load can be deferred.
        # Metadata, settings and providers always come from the current files.
        private def deferSoftware(port : String, name : String, versions : Array(String), data, stamps)
            available = AvailableSoftware.new(port, name)
            @softwares << available
            fullName = available.fullName
            @catalogueIndex[fullName.downcase] ||= available
            (@shortNames[name.downcase] ||= [] of String) << fullName
            versions.each_with_index do |version, index|
                full = "#{fullName}-#{version}"
                key = full.downcase
                owner = @catalogueIndex[key] ||= available

                if owner.same?(available)
                    @releaseIndex[key] ||= {available, index}
                end
                (@shortNames["#{name}-#{version}".downcase] ||= [] of String) << full
            end
            available.deferVersions { versions.map_with_index { |version, i| loadSoftware(port, name, version, data, stamps[i]) } }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def loadSoftwareDatabase
            @catalogueChanged = false
            @softwares.clear
            @catalogueIndex.clear
            @releaseIndex.clear
            @shortNames.clear
            @preferences.clear
            @blacklistSelections.clear

            path = "#{@settings.rootPath}#{Path::SoftwaresDirectory}"

            index = CatalogueIndex.new(@settings.rootPath, writable: !@readOnly)
            portDirectories = Dir.children(path)

            @registry = Component::Registry.new

            portDirectories.each do |portDirectory|
                if portDirectory.starts_with?(ISM::Port::Default::OpeningDirectoryPrefix)
                    next
                end

                root = File.join(path, portDirectory)

                unless @registry.scan(root, portDirectory)
                    next
                end
                portSoftwareDirectories = Dir.children(root).select { |entry| !entry.starts_with?(".") && Dir.exists?(File.join(root, entry)) }

                portSoftwareDirectories.each do |softwareDirectory|
                    versionDirectories = Dir.children("#{path}#{portDirectory}/#{softwareDirectory}")
                    softwaresInformations = Array(Software::Information).new

                    versionDirectories.delete(Core::Security::Vulnerability::Default::Filename)
                    if versionDirectories.empty?
                        next
                    end

                    stamps = versionDirectories.map { |version| index.stamp(portDirectory, softwareDirectory, version) }

                    if stamps.all? { |stamp| index.known?(stamp) }
                        deferSoftware(portDirectory, softwareDirectory, versionDirectories, index.data, stamps)
                        next
                    end

                    versionDirectories.each_with_index do |version, position|
                        loaded = loadSoftware(portDirectory, softwareDirectory, version, index.data, stamps[position])
                        softwaresInformations << loaded
                        unless loaded.resources.empty?
                            @registry.add(loaded)
                        end
                        if loaded.resources.empty? && loaded.port == portDirectory && loaded.name == softwareDirectory && loaded.version == version
                            index.record(stamps[position])
                        end
                    end

                    available = AvailableSoftware.new(portDirectory, softwareDirectory, softwaresInformations)
                    @softwares << available
                    indexSoftware(available)

                end

            end

            unless @readOnly
                index.publish
            end

            rescue exception
                ISM::Error.report(exception,
                                  message: ISM::Error::Default::LoadSoftwareDatabaseFailure % path)
        end

        def loadPortsDatabase
            path = "#{@settings.rootPath}#{Path::PortsDirectory}"

            portsFiles = Dir.children(path).select { |filename| filename.ends_with?(".inf") }

            portsFiles.each do |portFile|
                path = ISM::Port.filePath(portFile.rchop(".inf"))
                @ports << ISM::Port.loadConfiguration(path)
            end

            rescue exception
                ISM::Error.report(exception)
        end

        private def loadMirrorsDatabase
            path = "#{@settings.rootPath}#{Path::MirrorsDirectory}"

            mirrorsFiles = Dir.children(path).select { |filename| filename.ends_with?(".inf") }

            if mirrorsFiles.size == 0
                @mirrors << ISM::Mirror.loadConfiguration
            else
                mirrorsFiles.each do |mirrorFile|
                    path = ISM::Mirror.filePath(mirrorFile.rchop(".inf"))
                    @mirrors << ISM::Mirror.loadConfiguration(path)
                end
            end

            rescue exception
                ISM::Error.report(exception)
        end

        private def loadInstalledSoftware(port : String, name : String, version : String) : Software::Information
            begin
                software = Software::Information.loadConfiguration("#{@settings.rootPath}#{Path::InstalledSoftwaresDirectory}#{port}/#{name}/#{version}/#{Filename::Information}")
                software.installedRecord = true
                return software
            rescue
                return Software::Information.new
            end

            rescue exception
                ISM::Error.report(exception)
        end

        def loadInstalledSoftwareDatabase
            path = "#{@settings.rootPath}#{Path::InstalledSoftwaresDirectory}"

            portDirectories = Dir.children(path)

            portDirectories.each do |portDirectory|
                root = File.join(path, portDirectory)

                unless Component.descriptor(root, portDirectory, "Port")["TYPE"] == ["Software"]
                    raise IO::Error.new("Invalid installed port #{portDirectory}")
                end
                portSoftwareDirectories = Dir.children(root).select { |name| Dir.exists?(File.join(root, name)) }

                portSoftwareDirectories.each do |softwareDirectory|
                    versionDirectories = Dir.children(  "#{path}#{portDirectory}/#{softwareDirectory}")

                    versionDirectories.each do |versionDirectory|

                        item = loadInstalledSoftware(portDirectory, softwareDirectory, versionDirectory)

                        if item.name.empty?
                            raise IO::Error.new("Invalid record for #{portDirectory}/#{softwareDirectory}/#{versionDirectory}")
                        end
                        @installedSoftwares << item

                    end

                end

            end

            rescue exception
                ISM::Error.report(exception)
        end

        # Loads markers left by interrupted installs before dependency calculation.
        def loadPendingSoftwareInstallations
            @pendingSoftwareInstallations.clear
            @pendingReplacements.clear
            directory = pendingSoftwareInstallationsDirectory

            if Dir.exists?(directory)
                Dir.each_child(directory) do |filename|
                    if Default::PendingInstallationFilename.matches?(filename)
                        lines = File.read_lines(File.join(directory, filename))
                        identity = lines.first
                        @pendingSoftwareInstallations << identity

                        # A retry must finish the same replacement even if its new record already exists.
                        previous = lines[1]?

                        if previous && @installedSoftwares.any? { |entry| entry.fullVersionName == previous }
                            @pendingReplacements[identity] = previous
                        end
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def notePendingInstallation(software : Software::Information)
            @pendingSoftwareInstallations << software.fullVersionName
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Publishes the marker before writing installed files or metadata.
        # A retry still treats the software as incomplete if the process stops after writing its record.
        def beginSoftwareInstallation(software : Software::Information)
            identity = software.fullVersionName

            if @pendingSoftwareInstallations.includes?(identity)
                return
            end

            directory = pendingSoftwareInstallationsDirectory
            createSystemDirectory(directory)
            temporary = File.tempfile(Default::PendingInstallationTemporaryPrefix, nil, dir: directory)

            begin
                temporary.print(identity)
                previous = @versionReplacements[identity]?

                if previous && !software.passEnabled
                    temporary.print("\n", previous)
                end
                temporary.close
                updateInstalledRecords do
                    File.rename(temporary.path, pendingSoftwareInstallationPath(identity: identity))
                    @pendingSoftwareInstallations << identity
                end
            ensure
                temporary.close
                File.delete?(temporary.path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def finishSoftwareInstallation(software : Software::Information)
            if @libraryProviders.selected?
                verifyLibraryCache
                @libraryProviders.clearSelection
            end

            previous = replacedVersion(software: software)

            if previous
                finishVersionReplacement(software: software, previous: previous)
            end

            installationManager.not_nil!.request(Core::TaskChannel::Operation::Complete)
            forgetPendingInstallation(software)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def forgetPendingInstallation(software : Software::Information)
            identity = software.fullVersionName
            @pendingSoftwareInstallations.delete(identity)
            @pendingReplacements.delete(identity)
            unless software.passEnabled
                @versionReplacements.delete(identity)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Retire only the selected release after the new installer and its cleanup have succeeded.
        # Example: replacing 2.0 with 2.1 preserves a separately installed 1.0.
        private def finishVersionReplacement(software : Software::Information, previous : Software::Information)
            if !File.file?(software.installedFilePath)
                raise IO::Error.new(Default::MissingReplacementRecord % software.fullVersionName)
            end

            unlock = targetSystemInformation.handleChroot

            begin
                if unlock
                    Core::Security.unlockSystemAccess(commandLine: self)
                end

                updateInstalledRecords do
                    files = software.installedFiles.dup
                    retireObsoleteFiles(previous: previous, installedFiles: files, privileged: unlock || @settings.rootPath == "/")
                    replaceInstalledFileList(software: software, remaining: files)
                    File.delete(previous.installedFilePath)
                    File.delete?(Software::Configuration::Lifecycle.descriptor(previous))
                    File.delete?(File.join(File.dirname(previous.installedFilePath), Software::Configuration::Default::Map))
                    directory = File.dirname(previous.installedFilePath)

                    if Dir.empty?(directory)
                        Dir.delete(directory)
                    end

                    @installedSoftwares.reject! { |entry| entry.fullVersionName == previous.fullVersionName }
                end
            ensure
                if unlock
                    Core::Security.lockSystemAccess(commandLine: self)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Waits only while an installed-state query is using the database.
        # The lock covers publication, leaving downloads and builds open to queries.
        private def updateInstalledRecords(&)
            lock = Core::Security.runAsSuperUser do
                Core::OperationGuard.acquireResource(resource: ISM::Core::OperationGuard::Default::Resource::Installed, shared: false, blocking: true)
            end

            if !lock
                raise IO::Error.new(Core::Notification::Default::OperationBusyReason)
            end

            begin
                yield
            ensure
                lock.close
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def pendingSoftwareInstallationsDirectory : String
            return File.join(@settings.rootPath, Path::PendingInstallationsDirectory)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def pendingSoftwareInstallationPath(identity : String) : String
            return File.join(pendingSoftwareInstallationsDirectory, Digest::SHA256.hexdigest(identity))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def selectedKernel(identityOnly : Bool = false) : Software::Information
            return KernelSettings.selected(identityOnly: identityOnly)

            rescue exception
                ISM::Error.report(exception)
        end

        def kernelIsSelected
            return selectedKernel(identityOnly: true).isValid

            rescue exception
                ISM::Error.report(exception)
        end

        def reportMissingDependency(missingDependency : Software::Information, relatedSoftware : Software::Information)
            @unavailableDependencySignals.push([relatedSoftware, missingDependency])

            rescue exception
                ISM::Error.report(exception)
        end

        # Saves installed file ownership and checksums with the package record.
        # Example: a completed install writes its file records into Information.inf.
        def addInstalledSoftware(softwareInformation : Software::Information,
                                 installedFiles : Array(Software::Information::InstalledFile) = Array(Software::Information::InstalledFile).new,
                                 transferredSymlinks : Set(String) = Set(String).new)
            updateInstalledRecords do
                softwareInformation.installedFiles = retainEarlierPassFiles(software: softwareInformation, installedFiles: installedFiles)
                @registry.record(softwareInformation)
                softwareInformation.writeConfiguration(softwareInformation.installedFilePath)
                unless softwareInformation.passEnabled
                    Software::Configuration::Lifecycle.pin(softwareInformation)
                end
                removeTransferredSymlinkOwners(software: softwareInformation, paths: transferredSymlinks)
                @installedSoftwares.reject! { |installed| installed.fullVersionName == softwareInformation.fullVersionName }
                # Keep the saved selection independent of later changes to the installer.
                # For example, disabling Pass1 after recording must not alter the database.
                installed = softwareInformation.dup
                installed.installedRecord = true
                installed.options = softwareInformation.options.clone
                @installedSoftwares << installed
                @globalBuild = nil

                if installed.providedEnvironment.any? { |variable| variable.scope == Core::Environment::Declaration::System }
                    refreshEnvironment
                end
            end

            rescue exception
                ISM::Error.report(exception)
        end

        # Each pass shares the version record. Keep earlier paths and prefer freshly captured checksums.
        # Example: Pass2 records /usr/bin/ar without dropping Pass1's /tools/bin target archiver.
        private def retainEarlierPassFiles(software : Software::Information,
                                           installedFiles : Array(Software::Information::InstalledFile)) : Array(Software::Information::InstalledFile)
            if !software.passEnabled || !File.exists?(software.installedFilePath)
                return installedFiles
            end

            previous = Software::Information.loadConfiguration(path: software.installedFilePath)
            currentPaths = installedFiles.map { |file| file.path }.to_set

            retained = previous.installedFiles.reject do |file|
                currentPaths.includes?(file.path)
            end
            return installedFiles + retained
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Removes the old claims after the new owner records the installed symlinks.
        private def removeTransferredSymlinkOwners(software : Software::Information, paths : Set(String))
            if paths.empty?
                return
            end

            recordedPaths = software.installedFilePaths.to_set

            @installedSoftwares.each do |previous|
                unless previous.fullName == software.fullName && previous.fullVersionName != software.fullVersionName
                    next
                end

                remaining = previous.installedFiles.reject do |file|
                    paths.includes?(file.path) && recordedPaths.includes?(file.path)
                end
                if remaining.size == previous.installedFiles.size
                    next
                end

                replaceInstalledFileList(software: previous, remaining: remaining)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Publishes a complete replacement record after removing old ownership claims.
        # Example: a failed write leaves the original Information.inf available for retry.
        private def replaceInstalledFileList(software : Software::Information, remaining : Array(Software::Information::InstalledFile))
            recordPath = software.installedFilePath
            temporaryPath = File.tempname(ISM::CommandLine::Default::InstalledRecordTemporaryPrefix, nil, dir: File.dirname(recordPath))
            oldFiles = software.installedFiles

            begin
                software.installedFiles = remaining
                software.toInformationFile(temporaryPath)
                File.chmod(temporaryPath, File.info(recordPath).permissions)
                File.rename(temporaryPath, recordPath)
            rescue exception
                software.installedFiles = oldFiles
                raise exception
            ensure
                File.delete?(temporaryPath)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Cleans only recorded entries in the offline target after SystemBase finishes.
        # Example: an unrecorded /tools/local file keeps its parent directory in place.
        def removeCrossToolchain
            root = File.realpath(@settings.rootPath)

            if root == "/"
                return
            end

            tools = File.expand_path(@settings.toolsPath).rstrip('/')

            if tools != File.join(root, Path::ToolsDirectory.rstrip('/'))
                return
            end

            updateInstalledRecords do
                removed = Core::Security.runAsSuperUser do
                    removeRecordedTools(root: root, tools: tools)
                end

                @installedSoftwares.each do |software|
                    remaining = software.installedFiles.reject { |file| removed.includes?(file.path) }

                    if remaining.size != software.installedFiles.size
                        replaceInstalledFileList(software: software, remaining: remaining)
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Visit children first and keep records for protected or nonempty directories.
        # Example: /tools/bin/ar is handled before /tools/bin.
        private def removeRecordedTools(root : String, tools : String) : Set(String)
            guard = Software::SecurityMetadata::MountGuard.new(root: root, reportSkippedMounts: false)
            prefix = "/#{Path::ToolsDirectory.rstrip('/')}"
            paths = Set(String).new
            removed = Set(String).new

            @installedSoftwares.each do |software|
                software.installedFiles.each do |file|
                    if file.path == prefix || file.path.starts_with?("#{prefix}/")
                        paths.add(file.path)
                    end
                end
            end

            paths.to_a.sort_by { |path| -path.count('/') }.each do |recordedPath|
                path = absoluteUninstallPath(root: root, recordedPath: recordedPath)

                if path != tools && !path.starts_with?("#{tools}/")
                    next
                end

                if !guard.allowsMetadata?(path: path) || !toolParentsAreSafe(path: path, root: root)
                    next
                end

                guard.checkDestination(path: path)
                entry = File.info?(path, follow_symlinks: false)

                if entry && entry.directory?
                    if !Dir.empty?(path)
                        next
                    end

                    Dir.delete(path)
                elsif entry
                    if path == tools || (!entry.file? && !entry.symlink?)
                        next
                    end

                    File.delete(path)
                end

                removed.add(recordedPath)
            end

            return removed
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Refuse symlinked ancestors so /tools/bin cannot redirect cleanup into /usr/bin.
        private def toolParentsAreSafe(path : String, root : String) : Bool
            parent = File.dirname(path)
            parents = Array(String).new

            until parent == root
                parents << parent
                parent = File.dirname(parent)
            end

            parents.reverse_each do |directory|
                entry = File.info?(directory, follow_symlinks: false)

                if entry && !entry.directory?
                    return false
                end
            end

            return true
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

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
                    uninstallRecordedSoftware(software: software, paths: removalPlan[index],
                                              directories: directories, index: index, total: packages.size)

                    if index < packages.size - 1
                        ISM::Core::Notification.separator
                    end
                end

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

        # Removes obsolete entries and carries protected records into the incoming installation.
        # Example: a previous SystemBase /dev entry is retained while /dev is mounted.
        def removeObsoleteInstalledPaths(software : Software::Information,
                                         installedFiles : Array(Software::Information::InstalledFile), privileged : Bool) : Bool
            # Tag fresh captures before merging. Earlier checksums keep their original pass.
            installationPass = software.getEnabledPass

            if installationPass.empty?
                installationPass = Default::FinalInstallationPass
            end

            installedFiles.each do |file|
                file.installationPass = installationPass
            end

            if software.passEnabled
                return false
            end

            recordPath = software.installedFilePath

            if !File.exists?(recordPath)
                return false
            end

            previous = Software::Information.loadConfiguration(path: recordPath)
            return retireObsoleteFiles(previous: previous, installedFiles: installedFiles, privileged: privileged)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep inherited entries, configuration and shared libraries until their removal is safe.
        # Example: an older SONAME may still be required by a running system.
        private def retireObsoleteFiles(previous : Software::Information,
                                        installedFiles : Array(Software::Information::InstalledFile), privileged : Bool) : Bool
            newPaths = installedFiles.map { |file| file.path }.to_set
            # Only a final installation can retire its own old entries.
            missingFiles = previous.installedFiles.reject do |file|
                newPaths.includes?(file.path) || file.path == "/#{Software::Information::ShellRegistryPath}"
            end
            obsoleteFiles, inheritedFiles = missingFiles.partition do |file|
                name = @retiringLibraries[file.path]?

                if name
                    file.retiredSoname = name
                end

                !@libraryInspectionIncomplete && !file.retiredSoname && file.installationPass == Default::FinalInstallationPass &&
                    (!file.path.starts_with?(Software::Configuration::Lifecycle::Default::ConfigRoot) || !!file.distributedChecksum) && !Default::SharedLibraryPath.matches?(File.basename(file.path))
            end

            installedFiles.concat(inheritedFiles)
            inheritedFiles.each do |file|
                newPaths.add(file.path)
            end

            if obsoleteFiles.empty?
                return false
            end

            root = File.realpath(@settings.rootPath)

            ISM::Core::Security.runAsSuperUser(validCondition: privileged) do
                mountGuard = ISM::Software::SecurityMetadata::MountGuard.new(root: root, reportSkippedMounts: false)

                protectedFiles, removableFiles = obsoleteFiles.partition do |file|
                    obsoletePathIsProtected(root: root, recordedPath: file.path, mountGuard: mountGuard)
                end
                removal = previous.dup
                removal.installedFiles = removableFiles
                paths = planUninstallPaths(packages: [removal], retainedFilePaths: newPaths).first

                paths.each do |path|
                    mountGuard.checkDestination(path: path)
                end

                directories = Set(String).new

                paths.each do |path|
                    if entry = File.info?(path, follow_symlinks: false)
                        if entry.directory?
                            directories << path
                        else
                            File.delete(path)
                        end
                    end
                end

                removeEmptyUninstallDirectories(directories: directories)
                installedFiles.concat(protectedFiles)
                return !paths.empty?
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Read extra search directories from the target only when a cache already exists.
        # Example: a private plugin directory outside the cache remains private.
        def loadLibraryDirectories(root : String)
            if @libraryDirectoriesLoaded
                return
            end

            loader = @libraryProviders.loader(root: root, required: false)

            if loader && Core::LibraryDependencies.resolveTargetFile(root: root, path: Core::LibraryProviders::Default::CacheLocation)
                output = runLoaderCommand(command: loader + Core::LibraryProviders::Default::InspectArguments)
                @libraryProviders.readDirectories(cache: output)
            end
            @libraryDirectoriesLoaded = true
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep the selected runtime links intact and check the resulting cache before continuing.
        # Example: a downgrade must still select the lower release after ldconfig runs.
        def refreshLibraryCache
            root = File.realpath(@settings.rootPath)

            if root != "/" && !targetSystemInformation.handleChroot
                return
            end

            @libraryProviders.verify(root: root)
            loader = @libraryProviders.loader(root: root)

            if !loader
                return
            end

            runLoaderCommand(command: loader + Core::LibraryProviders::Default::RefreshArguments)
            verifyLibraryCache
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Check again after deployment before clearing the pending installation marker.
        # Example: a deploy hook may have redirected the SONAME link.
        private def verifyLibraryCache
            root = File.realpath(@settings.rootPath)
            loader = @libraryProviders.loader(root: root)

            if !loader
                @libraryProviders.verify(root: root)
                return
            end

            cache = runLoaderCommand(command: loader + Core::LibraryProviders::Default::InspectArguments)
            @libraryProviders.verify(root: root, cache: cache)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Capture diagnostics without opening the installation pane.
        # Example: an unwritable cache directory reports the command and its exit status.
        private def runLoaderCommand(command : String) : String
            output = IO::Memory.new
            errors = IO::Memory.new
            locale = {Core::LibraryDependencies::Default::EnvironmentVariable => Core::LibraryDependencies::Default::InspectionLocale}
            status = runSystemCommand(command: command, environment: locale, asRoot: true,
                                      output: output, error: errors, input: Process::Redirect::Close)
            if !status.success?
                raise IO::Error.new(Core::LibraryProviders::Default::CacheFailure % {command, status.exit_code, errors.to_s.strip.inspect})
            end

            return output.to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Check the installed system before retirement and recheck after removal.
        # Example: a missing provider keeps the previous libraries available for repair.
        def verifyInstalledLibraries : Core::LibraryDependencies::RuntimeReport
            root = File.realpath(@settings.rootPath)

            if root != "/" && !targetSystemInformation.handleChroot
                return Core::LibraryDependencies::RuntimeReport.new
            end

            puts
            Core::Notification.runningProcess(Core::Notification::Default::CheckingLibraries)
            installed = @installedSoftwares.uniq { |software| software.fullVersionName }
            report = inspectInstalledLibraries(root: root, installed: installed)

            if report.problems.empty? && removeRetiredLibraries
                return inspectInstalledLibraries(root: root, installed: installed)
            end

            return report
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Limit inspection diagnostics to the read-only scan. Cleanup errors still propagate.
        # Example: an inaccessible loader cache can leave the result incomplete.
        private def inspectInstalledLibraries(root : String, installed : Array(Software::Information))
            return Core::LibraryDependencies.new(root: root, installed: installed).runtimeReport
        rescue exception : IO::Error | ArgumentError
            incomplete = Core::LibraryDependencies::RuntimeReport.new
            incomplete.problems << (Core::LibraryDependencies::Default::IncompleteRuntime % exception.message.to_s.inspect)
            return incomplete
        end

        # Run only after every installer and rebuild in the plan has succeeded.
        # Example: a failed editor rebuild leaves libdemo.so.1 recorded for the next attempt.
        def removeRetiredLibraries : Bool
            if !@pendingSoftwareInstallations.empty?
                return false
            end

            installed = @installedSoftwares.uniq { |software| software.fullVersionName }

            owners = installed.select do |software|
                software.installedFiles.any? { |file| file.retiredSoname }
            end

            if owners.empty? || installed.any? { |software| software.name.empty? }
                return false
            end

            root = File.realpath(@settings.rootPath)
            guard = Software::SecurityMetadata::MountGuard.new(root: root, reportSkippedMounts: false)
            removable = removableLibraryPaths(root: root, guard: guard, installed: installed)

            if removable.empty?
                return false
            end

            unlock = targetSystemInformation.handleChroot

            begin
                if unlock
                    Core::Security.unlockSystemAccess(commandLine: self)
                end

                updateInstalledRecords do
                    owners.each do |owner|
                        removeLibraryFiles(owner: owner, removable: removable, root: root, guard: guard, privileged: unlock || root == "/")
                    end
                end

                if unlock || root == "/"
                    refreshLibraryCache
                end
            ensure
                if unlock
                    Core::Security.lockSystemAccess(commandLine: self)
                end
            end

            return true
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Examine the final installed inventory, including software outside the installation plan.
        # Example: keep a library if a rebuilt executable still requests its old SONAME.
        private def removableLibraryPaths(root : String, guard : Software::SecurityMetadata::MountGuard, installed)
            files = Hash(String, Software::Information::InstalledFile).new
            shared = Set(String).new
            linked = Set(String).new
            objects = Array(String).new

            installed.each do |software|
                software.installedFiles.each do |file|
                    path = resolveUninstallPath(root: root, recordedPath: file.path)

                    if !path || !guard.allowsMetadata?(path: path)
                        if file.checksum
                            return Set(String).new
                        end

                        next
                    end

                    if files.has_key?(path)
                        shared << path
                    end
                    files[path] = file

                    info = File.info?(path, follow_symlinks: false)

                    if !info && file.checksum
                        return Set(String).new
                    end

                    if info && info.file?
                        objects << path
                    elsif info && info.symlink? && !file.retiredSoname
                        target = Core::LibraryDependencies.resolveTargetFile(root: root, path: file.path)

                        if target
                            linked << target
                        end
                    end
                end
            end

            return unusedLibraryPaths(root: root, guard: guard, files: files, shared: shared, linked: linked, objects: objects)
        rescue exception : IO::Error | ArgumentError
            # An incomplete scan does not prove that the old library is unused.
            return Set(String).new
        end

        # Group links and providers so a single remaining reference protects the entire group.
        # Example: a DT_NEEDED entry for libdemo.so.1 also protects libdemo.so.1.2.
        private def unusedLibraryPaths(root : String, guard : Software::SecurityMetadata::MountGuard,
                                       files, shared, linked, objects)
            needed = Set(String).new
            providers = Hash(String, String).new

            Core::LibraryDependencies.inspectObjects(paths: objects) do |path, architecture, entry|
                name = entry.soname

                if name
                    providers[path] = name
                end

                entry.needed.each do |dependency|
                    needed << File.basename(dependency)
                end
            end

            groups = files.select { |path, file| file.retiredSoname }.group_by { |path, file| file.retiredSoname }
            removable = Set(String).new

            groups.each do |name, entries|
                if !name || needed.includes?(name)
                    next
                end

                safe = entries.all? do |path, file|
                    target = Core::LibraryDependencies.resolveTargetFile(root: root, path: file.path)
                    target && providers[target]? == name && files[target]?.try { |record| record.retiredSoname } == name &&
                        !untrackedRuntimeLink(target: target, name: name, files: files) &&
                        !shared.includes?(path) && !linked.includes?(path) && !needed.includes?(File.basename(path)) &&
                        libraryFileMatches(root: root, guard: guard, path: path, file: file)
                end

                if safe
                    entries.each do |path, file|
                        removable << path
                    end
                end
            end

            return removable
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A loader-created link may have no ownership record. Do not leave it dangling.
        # Example: ldconfig can create libdemo.so.1 beside a staged libdemo.so.1.2.
        private def untrackedRuntimeLink(target : String, name : String, files) : Bool
            if File.basename(name) != name
                return true
            end

            link = File.join(File.dirname(target), name)
            return !files.has_key?(link) && File.symlink?(link)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Only retire unchanged final-pass files under the original target root.
        # Example: retain a link redirected by the administrator.
        private def libraryFileMatches(root : String, guard : Software::SecurityMetadata::MountGuard,
                                       path : String, file : Software::Information::InstalledFile) : Bool
            if !file.checksum || file.installationPass != Default::FinalInstallationPass || file.path.starts_with?("/etc/")
                return false
            end

            if obsoletePathIsProtected(root: root, recordedPath: file.path, mountGuard: guard)
                return false
            end

            guard.checkDestination(path: path)
            current = Software::Information::InstalledFile.capture(path: file.path, installedPath: path)
            return !current.nil? && current.checksum == file.checksum
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Recheck paths before unlinking and publish the remaining ownership record atomically.
        # Example: remove the recorded libdemo.so.1 link before its libdemo.so.1.2 target.
        private def removeLibraryFiles(owner : Software::Information, removable : Set(String), root : String,
                                       guard : Software::SecurityMetadata::MountGuard, privileged : Bool)
            paths = Hash(String, Software::Information::InstalledFile).new

            owner.installedFiles.each do |file|
                if !file.retiredSoname
                    next
                end

                path = resolveUninstallPath(root: root, recordedPath: file.path)

                if path && removable.includes?(path)
                    paths[path] = file
                end
            end

            if paths.empty?
                return
            end

            Core::Security.runAsSuperUser(validCondition: privileged) do
                paths.each do |path, file|
                    if !libraryFileMatches(root: root, guard: guard, path: path, file: file)
                        return
                    end
                end

                paths.keys.sort_by { |path| File.symlink?(path) ? 0 : 1 }.each do |path|
                    if root == "/" && !File.symlink?(path)
                        @libraryRestarts.remember(path: path)
                    end

                    File.delete(path)
                end
            end

            removed = paths.values.to_set
            remaining = owner.installedFiles.reject { |file| removed.includes?(file) }
            replaceInstalledFileList(software: owner, remaining: remaining)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks both the recorded location and its resolved parent without following the final link.
        # Example: /devices/tty is protected if /devices points into the protected /dev mount.
        private def obsoletePathIsProtected(root : String, recordedPath : String,
                                            mountGuard : Software::SecurityMetadata::MountGuard) : Bool
            path = absoluteUninstallPath(root: root, recordedPath: recordedPath)

            if path == root
                return false
            end

            if !mountGuard.allowsMetadata?(path: path)
                return true
            end

            resolvedPath = resolveUninstallPath(root: root, recordedPath: recordedPath)
            return !resolvedPath.nil? && !mountGuard.allowsMetadata?(path: resolvedPath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Assigns a shared path to the last removed owner and excludes retained owners.
        # Example: removing both versions schedules their shared binary exactly once.
        private def planUninstallPaths(packages : Array(Software::Information), retainedFilePaths : Set(String) = Set(String).new) : Array(Array(String))
            root = File.realpath(@settings.rootPath)
            removedVersions = packages.map { |software| software.fullVersionName }.to_set
            retainedPaths = Set(String).new
            resolvedPaths = Hash(String, String?).new
            lastOwners = Hash(String, Int32).new
            plan = Array.new(packages.size) { Array(String).new }

            retainedFilePaths.each do |recordedPath|
                if path = resolveUninstallPath(root: root, recordedPath: recordedPath)
                    retainedPaths << path
                end
            end

            @installedSoftwares.each do |software|
                if removedVersions.includes?(software.fullVersionName)
                    next
                end

                software.installedFiles.each do |file|
                    resolvedPaths.fetch(file.path) do
                        resolvedPaths[file.path] = resolveUninstallPath(root: root, recordedPath: file.path)
                    end

                    if path = resolvedPaths[file.path]
                        retainedPaths << path
                    end
                end
            end

            guard = Software::SecurityMetadata::MountGuard.new(root)
            protectedPaths = Set(String).new

            packages.each_with_index do |software, index|
                preserved = Array(String).new

                software.installedFiles.each do |file|
                    if Software::Configuration::Lifecycle.pinned?(software: software, path: file.path) ||
                       Software::Configuration::Lifecycle.retain?(file: file, root: root, guard: guard)
                        protectedPaths << absoluteUninstallPath(root, file.path)
                        preserved << file.path
                        next
                    end
                    resolvedPaths.fetch(file.path) do
                        resolvedPaths[file.path] = resolveUninstallPath(root: root, recordedPath: file.path)
                    end

                    if path = resolvedPaths[file.path]
                        if !retainedPaths.includes?(path)
                            lastOwners[path] = index
                        end
                    end
                end
                Software::Configuration::Lifecycle.remember(software, preserved)
            end

            lastOwners.each do |path, index|
                unless protectedPaths.includes?(path)
                    plan[index] << path
                end
            end

            return plan
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Validates a recorded path and expands it under the target root.
        # Example: /usr/bin/sh becomes /mnt/ism/usr/bin/sh for an offline target.
        private def absoluteUninstallPath(root : String, recordedPath : String) : String
            if !recordedPath.starts_with?('/') || recordedPath.split('/').includes?("..")
                raise ArgumentError.new((ISM::CommandLine::Default::InvalidInstalledPathText % {recordedPath}))
            end

            return File.expand_path(recordedPath.lchop('/'), root)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Resolves parent directories within the target root without following the final entry.
        # Example: a dangling symlink can be removed without opening its target.
        private def resolveUninstallPath(root : String, recordedPath : String) : String?
            path = absoluteUninstallPath(root: root, recordedPath: recordedPath)

            if path == root
                return nil
            end

            parent = File.realpath(File.dirname(path))
            prefix = "#{root.rstrip('/')}/"

            if parent != root && !parent.starts_with?(prefix)
                raise ArgumentError.new((ISM::CommandLine::Default::InstalledPathIsOutsideTheTargetRootText % {recordedPath}))
            end

            return File.join(parent, File.basename(path))

            rescue File::NotFoundError
                return nil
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

        # Removes empty directories deepest first, preserving any untracked content.
        # Example: a shared directory containing a personal file stays in place.
        private def removeEmptyUninstallDirectories(directories : Set(String))
            directories.to_a.sort_by { |path| -path.count('/') }.each do |path|
                information = File.info?(path, follow_symlinks: false)

                if information && information.directory? && Dir.empty?(path)
                    Dir.delete(path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def softwareAnyVersionInstalled(fullName : String) : Bool

            @installedSoftwares.each do |installedSoftware|

                if fullName == installedSoftware.fullName && !installedSoftware.passEnabled
                    return true
                end

            end

            return false

            rescue exception
                ISM::Error.report(exception)
        end

        def softwareIsRequestedSoftware(software : Software::Information) : Bool
            return @requestedSoftwares.any? { |entry| entry.fullVersionName == software.fullVersionName}

            rescue exception
                ISM::Error.report(exception)
        end

        # True only when this version and its active options match the installed selection.
        # A different pass or option set stays eligible for the existing installation workflow.
        def sameInstalledSoftwareSelection?(software : Software::Information) : Bool
            if !softwareIsInstalled(software)
                return false
            end

            installed = loadInstalledSoftware(software.port, software.name, software.version)

            if !installed.isValid
                return false
            end

            installedOptions = installed.options.select { |option| option.active }.map { |option| option.name }.sort
            requestedOptions = software.options.select { |option| option.active }.map { |option| option.name }.sort
            return installedOptions == requestedOptions && !buildChanged?(installed: installed)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def softwareIsInstalled(software : Software::Information) : Bool
            if !@pendingSoftwareInstallations.empty? && @pendingSoftwareInstallations.includes?(software.fullVersionName)
                return false
            end

            installedOne = Software::Information.new

            if File.exists?(software.installedFilePath)
                installedOne = Software::Information.loadConfiguration(software.installedFilePath)
            end

            if @planningSoftware && !software.passEnabled && installedOne.providedEnvironment != software.providedEnvironment
                return false
            end
            alreadyInstalled = installedOne.isValid

            if @planningSoftware && alreadyInstalled && !software.passEnabled && localRequirementsChanged?(installedOne)
                return false
            end
            review = @securityAssessment

            if review && alreadyInstalled && review.needsRepair(installed: installedOne, incoming: software)
                return false
            end

            if !alreadyInstalled && !software.passEnabled || !alreadyInstalled && software.passEnabled && !@systemInformation.crossToolchainFullyBuilt
                return false
            else

                installedOneOptions = installedOne.options.map { |entry| entry.active ? entry.name : "" }.reject { |entry| entry.empty? }.sort
                softwareOptions = software.options.map { |entry| entry.active ? entry.name : "" }.reject { |entry| entry.empty? }.sort

                #Case when requested software have an enabled pass
                if software.passEnabled

                    #If the installed one don't have enabled pass, that mean the software is already fully installed
                    #Case when the cross toolchain is already fully built: no need to build any pass
                    if !installedOne.passEnabled || @systemInformation.crossToolchainFullyBuilt
                        return true
                    else
                    #If not, we need to compare the pass numbers

                        installedOnePassNumber = installedOne.getEnabledPassNumber
                        softwarePassNumber = software.getEnabledPassNumber

                        #If the requested one have a lower number or equal, that mean the software is already installed
                        return softwarePassNumber <= installedOnePassNumber ? true : false
                    end

                else
                #Case when requested software don't have enabled pass

                    #If the installed one have an enabled pass, the requested software is not installed
                    if installedOne.passEnabled
                        return false
                    else
                    #If both don't have enabled pass, then we need to check both options to state what to do

                        optionAlreadyInstalled = (installedOneOptions & softwareOptions == softwareOptions)

                        #If the installed one have already the requested options or more, that mean it's already installed
                        if optionAlreadyInstalled
                            return true
                        else
                            return false
                        end

                    end

                end

            end

            #Just in case something go wrong
            return false

            rescue exception
                ISM::Error.report(exception)
        end

        # Return only the version explicitly selected for replacement. Passes keep their shared record.
        # Example: upgrading Python 3.13 leaves a separately installed Python 3.12 protected.
        def replacedVersion(software : Software::Information) : Software::Information?
            if software.passEnabled
                return nil
            end

            identity = @versionReplacements[software.fullVersionName]?

            if !identity
                return nil
            end

            previous = @installedSoftwares.find { |entry| entry.fullVersionName == identity }

            if !previous || previous.passEnabled || previous.fullName != software.fullName || previous.version == software.version ||
                @pendingSoftwareInstallations.includes?(identity)
                raise ArgumentError.new(Default::InvalidReplacement % {identity, software.fullVersionName})
            end

            return previous
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Compare versions only after a replacement has been selected.
        # Example: an older dependency can coexist with the newest release.
        def installationType(software : Software::Information) : Default::InstallationType
            previous = replacedVersion(software: software)

            if previous
                if SemanticVersion.parse(software.version) < SemanticVersion.parse(previous.version)
                    return Default::InstallationType::Downgrade
                end

                return Default::InstallationType::Upgrade
            end

            installed = @installedSoftwares.select do |entry|
                entry.fullName == software.fullName && !entry.passEnabled && !@pendingSoftwareInstallations.includes?(entry.fullVersionName)
            end
            if installed.any? { |entry| entry.version == software.version }
                return Default::InstallationType::Reinstallation
            end

            if installed.empty?
                return Default::InstallationType::New
            end

            return Default::InstallationType::AdditionalVersion
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Calculates one status per installation list entry in display order.
        # Example: a repeated hidden name is marked as a codependency rebuild.
        def getInstallationSoftwareStatuses(softwares : Array(Software::Information)) : Array(Symbol)
            seenSoftwareNames = Set(String).new
            statuses = Array(Symbol).new(softwares.size)

            index = 0

            while index < softwares.size
                software = softwares[index]

                if seenSoftwareNames.add?(software.hiddenName)
                    statuses << getSoftwareStatus(software: software)
                else
                    statuses << :codependency
                end

                index += 1
            end

            return statuses
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def getSoftwareStatus(software : Software::Information) : Symbol
            if software.passEnabled
                return softwareIsInstalled(software) ? :rebuild : :buildingPhase
            end

            case installationType(software: software)
            when Default::InstallationType::Upgrade
                return :update
            when Default::InstallationType::Downgrade
                return :downgrade
            when Default::InstallationType::AdditionalVersion
                return :additionalVersion
            when Default::InstallationType::Reinstallation
                if sameInstalledSoftwareSelection?(software: software)
                    return :rebuild
                end

                return :optionUpdate
            else
                return :new
            end

            rescue exception
                ISM::Error.report(exception)
        end

        def getAvailableSoftware(userEntry : String) : ISM::AvailableSoftware
            refreshSoftwareDatabase
            @catalogueIndex[userEntry.downcase]? || ISM::AvailableSoftware.new

            rescue exception
                ISM::Error.report(exception)
        end

        def getSoftwareInformation(userEntry : String, allowSearchByNameOnly = false) : Software::Information
            refreshSoftwareDatabase
            key = userEntry.downcase

            if allowSearchByNameOnly && !key.starts_with?('@')
                matches = @shortNames[key]?

                if matches && matches.size > 1
                    ISM::Core::Notification.ambiguousSearch(matches)
                    exitProgram(code: ISM::Core::ExitCode::AmbiguousSoftwareName)
                end
                unless matches && (match = matches.first?)
                    return Software::Information.new
                end
                key = match.downcase
            end

            # Dependency options and pass selections belong to the caller.
            if release = @releaseIndex[key]?
                return release[0].versions[release[1]].clone
            elsif available = @catalogueIndex[key]?
                return available.greatestVersion.clone
            end

            Software::Information.new

            rescue exception
                ISM::Error.report(exception)
        end

        def softwareIsGreatestVersion(information : Software::Information)
            latest = getAvailableSoftware(information.fullName).greatestVersion

            if latest.version.empty? || information.fullName != latest.fullName
                return false
            end
            SemanticVersion.parse(information.version) >= SemanticVersion.parse(latest.version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Starts a progress line with the heading used by this command.
        # Example: synchronization uses its own heading and waiting text.
        def startCalculationAnimation(title : String, text : String = Default::CalculationWaitingText)
            @calculationTitle = title
            resetCalculationAnimation
            puts

            if !@calculationTerminal
                print title
                STDOUT.flush
                return
            end

            playCalculationAnimation(text: text)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Restarts the sweep so the next call can draw immediately.
        # Example: a new calculation starts its highlight at the first character.
        def resetCalculationAnimation
            @calculationStartingTime = nil
            @frameIndex = 0
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Refreshes the progress line at most once every 40 milliseconds.
        # Example: dependency loops can call this after each software without flooding the terminal.
        def playCalculationAnimation(text : String = Default::CalculationWaitingText)
            progress = @softwareCalculation

            if progress
                progress.tick
                return
            end

            if !@calculationTerminal
                return
            end

            currentTime = Time.instant
            previousFrame = @calculationStartingTime

            if previousFrame && currentTime - previousFrame < 40.milliseconds
                return
            end

            Core::Notification.calculationProgress(title: @calculationTitle, text: text, frame: @frameIndex)
            @calculationStartingTime = currentTime
            @calculationFrameVisible = true
            @frameIndex += 1

            rescue exception
                ISM::Error.report(exception)
        end

        # Clears the active frame and restores any heading that fits beside the result.
        # Example: a second cleanup call leaves the result line in place.
        def cleanCalculationAnimation
            stopSoftwareCalculation

            if @calculationFrameVisible
                Core::Notification.clearCalculationProgress(title: @calculationTitle)
            end

            @calculationFrameVisible = false
            @calculationTitle = ""
            resetCalculationAnimation

            rescue exception
                ISM::Error.report(exception)
        end

        # Restores the cursor and removes detailed dependency progress before printing other output.
        def stopSoftwareCalculation
            progress = @softwareCalculation

            if progress
                @softwareCalculation = nil
                progress.finish

                if @calculationTerminal
                    print Core::SoftwareCalculationOutput::Default::Title
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def getRequestedSoftwares(list : Array(String), allowSearchByNameOnly = false) : Array(Software::Information)
            softwaresList = Array(Software::Information).new

            list.each do |entry|
                software = getSoftwareInformation(entry, allowSearchByNameOnly)

                if software.isValid
                    review = @securityAssessment

                    if @planningSoftware
                        if entry.downcase == software.name.downcase || entry.downcase == software.fullName.downcase
                            available = permitted(getAvailableSoftware(software.fullName))

                            if !available.versions.empty?
                                software = available.greatestVersion.clone

                                if review
                                    software = review.prefer(available: available, selected: software)
                                end
                            end
                        end

                        verifyAllowed(software: software)
                    end

                    softwaresList << software
                end
            end

            return softwaresList

            rescue exception
                ISM::Error.report(exception)
        end

        def setTerminalTitle(title : String)
            if !Core::Terminal.supportsTerminalTitle
                return
            end

            if @initialTerminalTitle == ""
                @initialTerminalTitle= "\e"
            end
            STDOUT << "\e]0; #{title}\e\\"

            rescue exception
                ISM::Error.report(exception)
        end

        def resetTerminalTitle
            setTerminalTitle(@initialTerminalTitle)

            rescue exception
                ISM::Error.report(exception)
        end

        # Converts catchable termination signals into normal exit hooks.
        # Example: Ctrl+C preserves status 130 and restores the dependency display.
        def installEmergencyCleanup
            at_exit { emergencyCleanup }

            [Signal::INT, Signal::TERM, Signal::HUP].each do |signal|
                signal.trap do |received|
                    if @shutdownSignal.nil?
                        @shutdownSignal = received
                        exit(ISM::Core::ExitCode::SignalOffset + received.value)
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Leaves durable installation records in place and cleans resources owned by this process.
        private def emergencyCleanup
            begin
                stopInterruptedInstallation
            ensure
                begin
                    restoreInterruptedTerminal
                ensure
                    begin
                        @taskCleanup.try(&.call)
                    rescue exception
                        Core::Notification.error(exception.message.to_s, nil, title: "Cleanup failed")
                    ensure
                        cleanupTemporaryKernelConfigurations
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Stops the generated task and closes the parent log with its interrupted status.
        private def stopInterruptedInstallation
            signal = @shutdownSignal

            if @supervisingInstallation
                Core::InstallationChildren.stop
            end
        rescue exception
            Core::Notification.error(exception.message.to_s, nil, title: "Cleanup failed")
        ensure
            display = @installationDisplay

            if display
                @installationDisplay = nil
                display.interrupt(signal: signal)
            end
        end

        # Clears progress before a fatal error or an exit prints anything else.
        def clearInterruptedProgress
            Core::Notification.restoreKernelInputMode
            Core::KernelCalculationOutput.interruptActive
            @softwareCalculation = nil

            if @calculationFrameVisible && @calculationTerminal
                Core::Notification.clearCalculationProgress(title: "")
                @calculationFrameVisible = false
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Returns the prompt to its own line and restores the title after a caught signal.
        private def restoreInterruptedTerminal
            clearInterruptedProgress

            if @shutdownSignal && STDOUT.tty?
                STDOUT.puts
                resetTerminalTitle
                STDOUT.flush
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Removes only unpublished kernel configuration workspaces created by this process.
        private def cleanupTemporaryKernelConfigurations
            @temporaryKernelConfigs.each do |path|
                FileUtils.rm_rf(File.dirname(path))
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def exitProgram(code : Int32)
            resetTerminalTitle
            exit code
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end


        def getUserAgreement : Bool

            loop do
                STDOUT.flush
                userInput = STDIN.gets.to_s

                if userInput.downcase == Default::YesReplyOption.downcase || userInput.downcase == Default::YesShortReplyOption.downcase
                    return true
                elsif userInput.downcase == Default::NoReplyOption.downcase || userInput.downcase == Default::NoShortReplyOption.downcase
                    return false
                else
                    return false
                end

            end

            rescue exception
                ISM::Error.report(exception)
        end

        def updateInstallationTerminalTitle(index : Int32, limit : Int32, port : String, name : String, version : String, passNumber = 0, action = Default::InstallingText)
            setTerminalTitle("#{Default::Name.capitalize} [#{(index+1)} / #{limit}]: #{action} @#{port}:#{name}#{passNumber == 0 ? "" : " (Pass#{passNumber})"} /#{version}/")

            rescue exception
                ISM::Error.report(exception)
        end

        private def updateUninstallationTerminalTitle(index : Int32, limit : Int32, port : String, name : String, version : String)
            setTerminalTitle("#{Default::Name.capitalize} [#{(index+1)} / #{limit}]: #{Default::UninstallingText} @#{port}:#{name} /#{version}/")

            rescue exception
                ISM::Error.report(exception)
        end

        # Removes the old software staging directory and recreates it as the service account.
        def cleanBuildingDirectory(path : String)
            prefix = File.expand_path(File.join(@settings.rootPath, Path::BuiltSoftwaresDirectory)).rstrip('/')
            workspace = File.expand_path(path).rstrip('/')

            if !workspace.starts_with?("#{prefix}/")
                raise IO::Error.new(Default::InvalidBuildWorkspaceText % {path.inspect})
            end

            parts = workspace.lchop("#{prefix}/").split('/')

            if parts.size != 2 || path.split('/').includes?("..")
                raise IO::Error.new(Default::InvalidBuildWorkspaceText % {path.inspect})
            end

            targetRoot = File.realpath(@settings.rootPath)
            directory = targetRoot

            Core::Security.runAsSuperUser do
                Path::BuiltSoftwaresDirectory.rstrip('/').split('/').each do |component|
                    directory = File.join(directory, component)
                    ensureBuildWorkspaceDirectory(path: directory, serviceOwned: component == File.basename(prefix))
                end

                directory = File.join(directory, parts.first)
                ensureBuildWorkspaceDirectory(path: directory, serviceOwned: true)
                workspace = File.join(directory, parts.last)
                information = File.info?(workspace, follow_symlinks: false)

                if information
                    if !information.directory?
                        raise IO::Error.new(Default::InvalidBuildWorkspaceText % {workspace.inspect})
                    end

                    FileUtils.rm_r(workspace)
                end
            end

            Dir.mkdir(workspace)

            rescue exception
                ISM::Error.report(exception)
        end

        # Corrects ownership only on the build root and its per-port directory.
        private def ensureBuildWorkspaceDirectory(path : String, serviceOwned : Bool)
            information = File.info?(path, follow_symlinks: false)

            if !information
                Dir.mkdir(path)
                information = File.info(path, follow_symlinks: false)
            end

            if !information.directory?
                raise IO::Error.new(Default::InvalidBuildWorkspaceText % {path.inspect})
            end

            if serviceOwned
                id = Core::Security::Default::Id

                if information.owner_id != id.to_s || information.group_id != id.to_s
                    File.chown(path, id, id, follow_symlinks: false)
                end
                if (information.permissions.to_i & 0o700) != 0o700
                    File.chmod(path, information.permissions.to_i | 0o700)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # The currently installing and interrupted software are excluded from bootstrap replay.
        def completedInstalledSoftwares : Array(Software::Information)
            return @installedSoftwares.reject do |software|
                @pendingSoftwareInstallations.includes?(software.fullVersionName)
            end.uniq { |software| software.fullVersionName }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def recordInstallationDetails(directoryNumber : UInt128, symlinkNumber : UInt128, fileNumber : UInt128, totalSize : UInt128)
            @totalInstalledDirectoryNumber += directoryNumber
            @totalInstalledSymlinkNumber += symlinkNumber
            @totalInstalledFileNumber += fileNumber
            @totalInstalledSize += totalSize

            rescue exception
                ISM::Error.report(exception)
        end

        # Import the descriptor and payload together. Never replace an existing local pair.
        def addPatch(path : String, software : Software::Information)
            PatchInformation.checkSource(software: software)
            patch = PatchInformation.patchPath(path: path)
            entry = PatchInformation::Entry.new(path: patch, local: true)
            entry.information.validateLocalAdvisories(software: software, settings: @settings)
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

        private def hostSystemInformationFilePath : String
            return "/#{CommandLine::SystemInformation::Default::SystemInformationFilePath}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def hostSystemInformation : CommandLine::SystemInformation
            return CommandLine::SystemInformation.loadConfiguration(hostSystemInformationFilePath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def targetSystemInformationFilePath : String
            return "#{@settings.rootPath}#{CommandLine::SystemInformation::Default::SystemInformationFilePath}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def targetSystemInformation : CommandLine::SystemInformation
            return CommandLine::SystemInformation.loadConfiguration(targetSystemInformationFilePath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def runTasks(   tasks : String,
                        asRoot = false,
                        viaChroot = false,
                        quiet = false,
                        input = Process::Redirect::Inherit,
                        output = Process::Redirect::Inherit,
                        error = Process::Redirect::Inherit) : Process::Status

            # Keep the script out of argv and the filesystem. Read it before starting
            # commands, even during bootstrap when /proc is unavailable in the target.
            command = Default::CommandFile::Shell
            flags = Default::CommandFile::CloseOnExec | Default::CommandFile::AllowSealing
            descriptor = LibC.createCommandFile("ism-command", flags)

            if descriptor.negative?
                raise RuntimeError.from_errno("Cannot create command file")
            end
            script = IO::FileDescriptor.new(descriptor)

            begin
                if descriptor < 3
                    raise IO::Error.new("Unsafe command descriptor")
                end
                if tasks.includes?('\0')
                    raise ArgumentError.new("Invalid command text")
                end
                script.print(tasks)
                script.write_byte(0_u8)
                script.flush
                script.rewind
                if LibC.fcntl(descriptor, Default::CommandFile::AddSeals, Default::CommandFile::SealWriteGrowShrinkAndSeals).negative?
                    raise RuntimeError.from_errno("Cannot seal command file")
                end

                reader = %q(IFS= read -r -d '' ism_script <&) + descriptor.to_s +
                         " && exec #{descriptor}<&- && " + %q(eval "$ism_script")
                arguments = ["-c", reader]

                if viaChroot
                    user = asRoot ? "0" : Core::Security::Default::Id.to_s
                    arguments = ["--userspec=#{user}:#{user}", "--groups=#{user}", "--", @settings.rootPath, command] + arguments
                    command = Default::CommandFile::Chroot.find! { |path| File::Info.executable?(path) }
                end

                return Core::Security.runAsSuperUser(validCondition: viaChroot || asRoot) do
                    script.close_on_exec = false
                    Process.run(command: command, args: arguments, shell: false,
                                env: viaChroot ? {"HOME" => "/var/lib/#{Default::Name}"} : nil,
                                input: quiet ? Process::Redirect::Close : input,
                                output: quiet ? Process::Redirect::Close : output,
                                error: quiet ? Process::Redirect::Close : error)
                end
            ensure
                script.close
            end

            rescue exception
                raisedError =  <<-ERROR
                System command failure
                command: #{command}
                viaChroot: #{viaChroot}
                ERROR

                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "runTasks",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: "Failed to execute the following process:\n#{raisedError}",
                                exception: exception)
        end

        # Run a privileged host utility without writing its arguments into the task script.
        # Example: a user comment is one literal argument even when it contains spaces.
        def runSystemCommand(executable : String, arguments : Array(String), error : IO, installerOutput : Bool = false) : Process::Status
            if installerOutput
                Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::InstallerCommandStartEvent)
            end

            status = Core::Security.runAsSuperUser do
                Process.run(command: executable, args: arguments, input: :close, output: :inherit,
                            error: error, env: {"LC_ALL" => "C"}, shell: false)
            end

            if installerOutput
                event = Core::InstallationOutput::Default::InstallerCommandEndEvent

                if !status.success?
                    event = Core::InstallationOutput::Default::InstallerCommandFailureEvent
                end

                Core::InstallationOutput.signalTaskNotification(event: event)
            end

            return status
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Run a host tool with literal arguments and verified standard input, as the current user.
        # Example: patch reads a verified buffer while the sources remain outside the chroot.
        def runSystemCommand(executable : String, arguments : Array(String), path : String, input : IO, quiet : Bool = false,
                             capture : IO? = nil) : Process::Status
            destination = quiet ? Process::Redirect::Close : Process::Redirect::Inherit

            return Process.run(command: executable, args: arguments, chdir: path, input: input,
                               output: capture || destination, error: destination, shell: false)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runSystemCommand(   command : String | Array(String),
                                path = "/", environment = Hash(String, String).new,
                                quiet = false,
                                asRoot = false,
                                viaChroot = true,
                                input = Process::Redirect::Inherit,
                                output = Process::Redirect::Inherit,
                                error = Process::Redirect::Inherit,
                                installerOutput : Bool = false) : Process::Status

            rootMode = false

            profile = String.new
            requestedCommands = String.new

            chrootAvailable = targetSystemInformation.handleChroot

            environmentCommand = String.build do |output|
                # Recipe arguments win. Never export software preferences to privileged helpers.
                if !asRoot && viaChroot
                    prefix = chrootAvailable ? "/" : @settings.rootPath
                    output << @providedBuild.exports(@buildSeries, @buildVariables, environment, prefix)
                    @buildVariables.each do |name, value|
                        if !environment.has_key?(name) || Core::Environment::Default::Flags.includes?(name)
                            output << "export " << name << "=" << Process.quote(value) << " && "
                        end
                    end
                end

                output << "HOME=/var/lib/#{Default::Name} "
                environment.each do |key, value|
                    if !/\A[A-Za-z_][A-Za-z0-9_]*\z/.matches?(key)
                        raise ArgumentError.new(Software::Default::Refused)
                    end

                    output << key << "=" << Process.quote(value) << " "
                end
            end

            if chrootAvailable || @settings.rootPath == "/"
                profile = <<-PROFILE
                if \[ -f "/etc/profile" \]; then
                    source /etc/profile
                fi
                PROFILE

                rootMode = asRoot
            else
                profile = <<-PROFILE
                umask 022
                LC_ALL=POSIX
                PATH=#{@settings.toolsPath}/bin:/usr/bin:/usr/sbin
                PROFILE
            end

            if command.is_a?(String)
                requestedCommands = "cd -- #{Process.quote(path.empty? ? "/" : path)} && #{environmentCommand} #{command}"
            else
                commands = command.map { |entry| "cd -- #{Process.quote(path.empty? ? "/" : path)} && #{environmentCommand} #{entry}" }

                if !asRoot && viaChroot && !@providedBuild.entries.empty?
                    commands.map! { |entry| "( #{entry} )" }
                end
                requestedCommands = commands.join("\n")
            end

            tasks = <<-TASKS
            #{profile}

            #{requestedCommands}
            TASKS

            # A recipe helper opens the pane only when its command is allowed to emit output.
            showInstallerOutput = installerOutput && !quiet

            if showInstallerOutput
                Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::InstallerCommandStartEvent)
            end

            process = runTasks( tasks: tasks,
                                asRoot: rootMode,
                                viaChroot: chrootAvailable && viaChroot && @settings.rootPath != "/",
                                quiet: quiet,
                                input: (quiet ? Process::Redirect::Close : input),
                                output: (quiet ? Process::Redirect::Close : output),
                                error: (quiet ? Process::Redirect::Close : error))

            if showInstallerOutput
                outputEvent = Core::InstallationOutput::Default::InstallerCommandEndEvent

                if !process.success?
                    outputEvent = Core::InstallationOutput::Default::InstallerCommandFailureEvent
                end

                Core::InstallationOutput.signalTaskNotification(event: outputEvent)
            end

            #TRACELOG-------------------------------------------------------------
            ISM::TraceLog.record(   accessor:   "CommandLine",
                                    function:   "runSystemCommand",
                                    message:    <<-TEXT
                                    Running command:
                                    #{@buildVariables.empty? && @providedBuild.entries.empty? ? tasks : Default::PreferenceText::Redacted}
                                    asRoot: #{rootMode}
                                    viaChroot: #{chrootAvailable && viaChroot}
                                    TEXT
            )
            #-------------------------------------------------------------TRACELOG

            return process

            rescue exception
                ISM::Error.report(exception)
        end

        def runFile(file : String, arguments = String.new, path = String.new, environment = Hash(String, String).new, installerOutput : Bool = false)
            requestedCommands = Process.quote(["./#{file}"] + Process.parse_arguments(arguments))

            process = runSystemCommand(command: requestedCommands, path: path, environment: environment,
                                       installerOutput: installerOutput)

            if !process.success?
                ISM::Core::Notification.runSystemCommandError(arguments: requestedCommands, path: path, environment: environment)
                exitProgram(code: ISM::Core::ExitCode::ExternalCommandFailure)
            end

            rescue exception
                ISM::Error.report(exception)
        end

        def cleanKernelSources
            requestedCommands = "#{kernelMakeCommand} clean"
            path = quoteKernelCommandPath(path: kernelPathForCommand(path: kernelSourcesPath))

            process = runSystemCommand( command: requestedCommands,
                                        asRoot: true,
                                        path: path)

            if !process.success?
                ISM::Core::Notification.runSystemCommandError(requestedCommands, path)
                exitProgram(code: ISM::Core::ExitCode::ExternalCommandFailure)
            end

            rescue exception
                ISM::Error.report(exception)
        end

        # Rebuilds after an install batch when its requirements are absent from the installed kernel.
        # Example: a package requiring CONFIG_USB triggers one build when USB is disabled.
        def rebuildKernelForInstalledRequirements
            if !@settings.autoBuildKernel || !kernelIsSelected
                return
            end

            puts
            Core::Notification.runningProcess(Core::Notification::Default::CheckingKernel)
            image = File.join(@settings.rootPath, "boot", "vmlinuz-#{publishedRelease}")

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
            systemMap = File.join(@settings.rootPath, "boot", "System.map-#{publishedRelease}")
            modules = File.join(@settings.rootPath, "lib", "modules", publishedRelease)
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
            process = runSystemCommand(executable: executable, arguments: arguments, path: "/",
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
            if @settings.rootPath != "/" || !File.file?("/proc/config.gz")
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
            return File.join(@settings.rootPath, "boot", "config-#{publishedRelease}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Generates a kernel .config and installs it only after Kconfig accepts the requirements.
        # Example: USB_CAMERA can pull in USB while an explicitly disabled EXPERT stays off.
        def generateKernelConfiguration
            targets, exact = kernelRequirements
            preference = kernelBuildPreference
            sourceKconfigPath = File.join(kernelSourcesPath, "Kconfig")

            if !File.file?(sourceKconfigPath)
                raise IO::Error.new(Default::KernelConfigurationSourcesMissingText % {sourceKconfigPath})
            end

            configPath = createTemporaryKernelConfig

            begin
                configuration, replacements = resolveKernelConfigurationWithExploration(
                    configPath: configPath,
                    targets: targets,
                    exact: exact,
                    preference: preference
                )
                installKernelConfiguration(configuration: configuration)
                saveKernelReplacements(replacements: replacements)
                Core::Notification.kernelResolutionStatus(solved: true)
            ensure
                removeTemporaryKernelConfig(configPath: configPath)
            end

            rescue failure : KernelConfiguration::ResolutionFailure
                Core::Notification.kernelResolutionStatus(solved: false)
                exitProgram(code: ISM::Core::ExitCode::KernelConfigurationFailure)
            rescue exception
                Core::Notification.kernelResolutionStatus(solved: false)
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "generateKernelConfiguration",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::CommandLine::Default::KernelConfigurationOperationFailedText,
                                exception: exception, kernelSymbols: true)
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
            targets, exact = KernelConfiguration.requirements(packages: softwares, recorded: @neededKernelOptions)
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

        # Reads the selected build mode from the target's ISM settings.
        # Example: buildKernelOptionsAsModule=false prefers a built-in USB driver.
        private def kernelBuildPreference : ISM::KernelDependencySolver::Default::KconfigTristate
            if @settings.buildKernelOptionsAsModule
                return ISM::KernelDependencySolver::Default::KconfigTristate::Module
            end

            return ISM::KernelDependencySolver::Default::KconfigTristate::Yes
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Creates a private Kconfig copy and returns its path for the caller to use and remove.
        # Example: a failed olddefconfig leaves the active .config untouched.
        private def createTemporaryKernelConfig(baselinePath : String = kernelConfigPath) : String
            configuration = String.new

            if File.file?(baselinePath)
                configuration = KernelDependencySolver.readKernelConfiguration(configPath: baselinePath)
            end

            return stageKernelConfiguration(configuration: configuration)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Stage a baseline from memory, including configurations extracted from an image.
        private def stageKernelConfiguration(configuration : String) : String
            parent = kernelConfigTemporaryDirectory
            directory = File.join(parent, "kernel-config-#{Random::Secure.hex(12)}")
            Dir.mkdir(directory, 0o700)
            begin
                configPath = File.join(directory, File.basename(kernelConfigPath))
                writeKernelConfiguration(configPath: configPath, configuration: configuration)
                @temporaryKernelConfigs.add(configPath)
                return configPath
            rescue exception
                FileUtils.rm_rf(directory)
                raise exception
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Removes the private working directory created for this temporary configuration.
        # Example: removing /tmp/ism/kernel-config-123/.config also removes kernel-config-123.
        private def removeTemporaryKernelConfig(configPath : String)
            FileUtils.rm_rf(File.dirname(configPath))
            @temporaryKernelConfigs.delete(configPath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Locates ISM's writable scratch directory for the target system.
        # Example: a chroot under /mnt/target uses /mnt/target/tmp/ism.
        private def kernelConfigTemporaryDirectory : String
            return File.join(@settings.rootPath, Path::TemporaryDirectory)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Replaces the scratch configuration with a fresh file owned by ISM.
        # Example: rewrite the candidate after a root-run Kconfig command generated it.
        private def writeKernelConfiguration(configPath : String, configuration : String)
            stagingPath = "#{configPath}.new"

            begin
                File.open(stagingPath, "w", perm: 0o600) do |file|
                    file << configuration
                end

                File.rename(stagingPath, configPath)
            ensure
                File.delete?(stagingPath)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Publishes a validated configuration with a same-directory rename.
        # Example: a root-owned source tree needs permission only for the final replacement.
        private def installKernelConfiguration(configuration : String)
            failure : Exception? = nil

            ISM::Core::Security.runAsSuperUser(validCondition: !File::Info.writable?(kernelSourcesPath)) do
                begin
                    publishKernelConfiguration(configuration: configuration)
                rescue exception
                    failure = exception
                end
            end

            if failure
                raise IO::Error.new(Default::KernelConfigurationPublishFailedText % {kernelConfigPath, failure.message})
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keeps the existing .config if writing or replacing the staging file fails.
        private def publishKernelConfiguration(configuration : String)
            stagingFile = File.tempfile(".#{Default::Name}-kconfig-", nil, dir: kernelSourcesPath)

            begin
                stagingFile << Component::Kernel.configure(configuration, selectedKernel)
                stagingFile.chmod(0o644)
                stagingFile.close
                File.rename(stagingFile.path, kernelConfigPath)
            ensure
                stagingFile.close
                File.delete?(stagingFile.path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Includes installed packages and the actual options of packages in this transaction.
        # Example: a replacement build's options supersede the installed copy of that version.
        private def kernelRequirementPackages : Array(Software::Information)
            packages = Hash(String, Software::Information).new

            (@installedSoftwares + @requestedSoftwares + @softwarePlannedForInstallation).each do |software|
                if !software.passEnabled
                    packages[software.fullVersionName] = software
                end
            end

            return packages.values
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Collects requirements and offers to explain conflicts before searching for a config.
        private def kernelRequirements
            return KernelConfiguration.requirements(packages: kernelRequirementPackages, recorded: @neededKernelOptions)
        rescue failure : KernelConfiguration::ResolutionFailure
            explainKernelResolutionFailure(failure: failure)
            raise failure
        end

        # Checks migrated names before rebuilding. Unresolved names are handled by the explorer.
        private def installedKernelRequirementsMet?(catalog : KernelOptionCatalog, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                                     exact : Hash(String, String), architecture : String, configuration : String) : Bool
            used = Hash(String, String).new
            resolvedTargets, resolvedExact = KernelConfiguration.resolveRequirements(catalog: catalog, targets: targets, exact: exact,
                architecture: architecture, packages: kernelRequirementPackages, recorded: @neededKernelOptions, replacements: loadKernelReplacements, used: used)
            unless KernelConfiguration.unmetRequirements(config: configuration, targets: resolvedTargets, exact: resolvedExact).empty?
                return false
            end
            Core::Notification.usedKernelReplacements(used)
            return true
        rescue failure : KernelConfiguration::ResolutionFailure
            return false
        end

        # Resolves the original requirements before offering to edit a temporary configuration.
        private def resolveKernelConfigurationWithExploration(configPath : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                                              exact : Hash(String, String), preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                                              catalog : KernelOptionCatalog? = nil) : Tuple(String, Hash(String, String))
            baseline = readKernelBaseline(configPath: configPath)
            replacements = loadKernelReplacements
            used = Hash(String, String).new

            begin
                configuration = resolveKernelConfiguration(configPath: configPath, targets: targets, exact: exact,
                    preference: preference, catalog: catalog, replacements: replacements, used: used)
                Core::Notification.usedKernelReplacements(used)
                return {configuration, Hash(String, String).new}
            rescue failure : KernelConfiguration::ResolutionFailure
                if explainKernelResolutionFailure(failure: failure) && (failure.canRetry? || failure.unresolvedSymbol)
                    catalog ||= KernelOptionCatalog.new(root: kernelSourcesPath, architecture: kernelConfigurationArchitecture)
                    result = editKernelConfiguration(configPath: configPath, baseline: baseline, targets: targets, exact: exact,
                        preference: preference, catalog: catalog, replacements: replacements, used: used, failure: failure)
                    if result
                        Core::Notification.usedKernelReplacements(used.select { |name, value| replacements[name]? == value })
                        return result
                    end
                end

                raise failure
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Shows the reason before offering more detail outside the installation output pane.
        private def explainKernelResolutionFailure(failure : KernelConfiguration::ResolutionFailure) : Bool
            showKernelResolutionReason(failure: failure)
            if !kernelResolutionAgreement(event: Core::InstallationOutput::Default::KernelExploreEvent,
                                          question: Core::Notification::Default::KernelExploreQuestion)
                return false
            end

            showKernelResolutionDetails(failure: failure)
            return true
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Highlights the reason label and any symbols in the underlying diagnostic.
        private def showKernelResolutionReason(failure : KernelConfiguration::ResolutionFailure)
            reason = Default::KernelResolutionReasonText % {failure.message}
            Core::Notification.kernelResolutionMessage(message: Core::Notification.colourReasonLabels(text: reason))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Gives the user context without printing the configuration or its values.
        private def showKernelResolutionDetails(failure : KernelConfiguration::ResolutionFailure)
            case failure.kind
            when KernelConfiguration::Default::FailureKind::Conflict
                Core::Notification.kernelResolutionMessage(message: Default::KernelConflictAdviceText)
            when KernelConfiguration::Default::FailureKind::MissingSymbol
                Core::Notification.kernelResolutionMessage(message: Default::KernelMissingSymbolAdviceText)
            when KernelConfiguration::Default::FailureKind::AmbiguousMigration
                Core::Notification.kernelResolutionMessage(message: Default::KernelMigrationAdviceText)
            else
                # Unmet requirements and solver limitations carry their own diagnostic details.
            end

            failure.details.each do |detail|
                Core::Notification.kernelResolutionMessage(message: detail)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Sends questions to the parent terminal when running in a generated task.
        private def kernelResolutionAgreement(event : String, question : String) : Bool
            token = Core::InstallationOutput.taskToken

            if token
                Core::InstallationOutput.signal(token: token, event: event)
                return STDIN.gets(chomp: true) == Core::InstallationOutput::Default::KernelAcceptedReply
            end

            return Core::Notification.kernelResolutionAgreement(question: question)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keeps edits and replacements in memory until Kconfig verifies them and the user approves.
        private def editKernelConfiguration(configPath : String, baseline : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                            exact : Hash(String, String), preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                            catalog : KernelOptionCatalog, replacements : Hash(String, String),
                                            used : Hash(String, String), failure : KernelConfiguration::ResolutionFailure) : Tuple(String, Hash(String, String))?
            symbols = catalog.editableSymbols.map { |name| KernelConfiguration::Default::KernelSymbolReference % {name} }.sort
            token = Core::InstallationOutput.taskToken

            if token
                Core::InstallationOutput.sendKernelSymbols(token: token, symbols: symbols)
            end

            edits = Hash(String, String).new
            pending = Hash(String, String).new

            loop do
                previousEdits = edits.dup
                changed = editKernelRequest(failure: failure, symbols: symbols, edits: edits, replacements: pending)

                if !changed
                    return nil
                end

                writeKernelConfiguration(configPath: configPath, configuration: baseline)
                begin
                    candidate = resolveKernelConfiguration(configPath: configPath, targets: targets, exact: exact, preference: preference,
                        catalog: catalog, replacements: replacements.merge(pending), edits: edits, used: used)
                    if kernelResolutionAgreement(event: Core::InstallationOutput::Default::KernelApplyEvent,
                                                 question: Core::Notification::Default::KernelApplyQuestion)
                        return {candidate, pending}
                    end
                    return nil
                rescue nextFailure : KernelConfiguration::ResolutionFailure
                    showKernelResolutionReason(failure: nextFailure)
                    showKernelResolutionDetails(failure: nextFailure)

                    if nextFailure.kind.conflict?
                        oldSymbol = failure.unresolvedSymbol

                        if oldSymbol
                            pending.delete(oldSymbol)
                        end
                        edits = previousEdits
                    else
                        failure = nextFailure
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Collects either an obsolete symbol's replacement or a Boolean settings change.
        private def editKernelRequest(failure : KernelConfiguration::ResolutionFailure, symbols : Array(String),
                                      edits : Hash(String, String), replacements : Hash(String, String)) : Bool
            oldSymbol = failure.unresolvedSymbol

            if oldSymbol
                replacement = chooseKernelReplacement(oldSymbol: oldSymbol, symbols: symbols, candidates: failure.replacementCandidates)

                if !replacement
                    return false
                end
                replacements[oldSymbol] = replacement
                return true
            end

            loop do
                answer = readKernelEditInput(symbols: symbols, replacement: false)

                if !answer
                    return false
                end

                action, _, label = answer.partition(" ")

                if symbols.includes?(label) && {"e", "d"}.includes?(action)
                    edits[label.lchop("CONFIG_")] = action == "e" ? "y" : "n"
                    return true
                end

                Core::Notification.kernelResolutionMessage(message: Default::KernelSymbolNotEditableText)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Asks for an explicit replacement. The flagged recipe symbol itself cannot be reused.
        private def chooseKernelReplacement(oldSymbol : String, symbols : Array(String), candidates : Array(String)) : String?
            if !kernelResolutionAgreement(event: Core::InstallationOutput::Default::KernelReplaceEvent,
                                          question: Core::Notification::Default::KernelReplaceQuestion)
                return nil
            end

            Core::Notification.kernelResolutionMessage(message: Default::KernelReplacementForText % {oldSymbol})
            eligible = candidates.select { |candidate| symbols.includes?(candidate) }

            if !eligible.empty?
                label = chooseNumberedKernelReplacement(symbols: eligible)
                return label.try { |selected| selected.lchop("CONFIG_") }
            end

            loop do
                answer = readKernelEditInput(symbols: symbols, replacement: true)

                if !answer || answer.empty?
                    return nil
                end

                if symbols.includes?(answer) && answer != "CONFIG_#{oldSymbol}"
                    return answer.lchop("CONFIG_")
                end

                Core::Notification.kernelResolutionMessage(message: Default::KernelSymbolNotEditableText)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Validates a one-based index and returns the corresponding symbol.
        private def chooseNumberedKernelReplacement(symbols : Array(String)) : String?
            Core::Notification.kernelReplacementList(symbols: symbols)

            loop do
                answer = readKernelReplacementNumber

                if !answer || answer.strip.empty? || answer == Core::InstallationOutput::Default::KernelNoInputReply
                    return nil
                end

                index = answer.strip.to_i?

                if index && 1 <= index <= symbols.size
                    return symbols[index - 1]
                end

                Core::Notification.kernelResolutionMessage(message: Default::KernelInvalidReplacementNumberText)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Uses the same numbered prompt for direct runs and generated installation tasks.
        private def readKernelReplacementNumber : String?
            token = Core::InstallationOutput.taskToken

            if token
                Core::InstallationOutput.signal(token: token, event: Core::InstallationOutput::Default::KernelReplacementNumberEvent)
                return STDIN.gets(chomp: true)
            end

            return Core::Notification.readKernelReplacementNumber
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Uses the CLI's symbol editor directly or asks the parent to run it.
        private def readKernelEditInput(symbols : Array(String), replacement : Bool) : String?
            token = Core::InstallationOutput.taskToken

            if token
                event = replacement ? Core::InstallationOutput::Default::KernelReplacementEvent : Core::InstallationOutput::Default::KernelEditEvent
                Core::InstallationOutput.signal(token: token, event: event)
                answer = STDIN.gets(chomp: true)

                if answer == Core::InstallationOutput::Default::KernelNoInputReply
                    return nil
                end
                return answer
            end

            if replacement
                return Core::Notification.readKernelSymbol(prompt: Core::Notification::Default::KernelReplacementPrompt, symbols: symbols)
            end

            return Core::Notification.readKernelEdit(symbols: symbols)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads approved replacements for the current kernel version and architecture.
        private def loadKernelReplacements : Hash(String, String)
            path = kernelReplacementSettingsPath
            settings = KernelReplacementSettings.load(path: path).replacements

            if settings.empty?
                return Hash(String, String).new
            end
            return settings[kernelReplacementScope]? || Hash(String, String).new
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Publishes approved replacements as one atomic update, preserving other kernel versions.
        private def saveKernelReplacements(replacements : Hash(String, String))
            if replacements.empty?
                return
            end

            path = kernelReplacementSettingsPath
            KernelReplacementSettings.merge(path: path, scope: kernelReplacementScope, changes: replacements)

            replacements.each do |obsolete, replacement|
                Core::Notification.kernelResolutionMessage(message: Default::KernelReplacementRecordedText % {replacement, obsolete})
            end
        rescue exception
            raise IO::Error.new(Default::KernelReplacementSettingsFailureText % {path, exception.message})
        end

        # Returns the target system's replacement database, independent of the active .config.
        private def kernelReplacementSettingsPath : String
            return File.join(@settings.rootPath, Path::SettingsDirectory, Default::KernelReplacementSettingsFilename)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Distinguishes kernels with different versions or Kconfig architectures.
        private def kernelReplacementScope : String
            return "#{selectedKernel(identityOnly: true).fullVersionName}:#{kernelConfigurationArchitecture}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Applies the user's changes without overriding an existing software or recorded requirement.
        private def applyKernelEdits(targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?), exact : Hash(String, String), edits : Hash(String, String))
            edits.each do |name, value|
                required = exact[name]?

                if (required && !KernelConfiguration.sameConfigValue?(expected: required, observed: value)) || (targets.has_key?(name) && targets[name].nil? && value == "n")
                    message = Default::KernelEditConflictsText % {name}
                    raise KernelConfiguration::ResolutionFailure.new(kind: KernelConfiguration::Default::FailureKind::Conflict, message: message)
                end

                exact[name] = value
                targets[name] = ISM::KernelDependencySolver::Default::KconfigTristate.fromConfig(value: value)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Seeds an empty temporary configuration with the kernel's defaults.
        private def readKernelBaseline(configPath : String) : String
            if File.size(configPath) == 0
                runKernelConfigTarget(configPath: configPath, target: Settings::Default::KernelConfigTargets[:initial])
            end

            return KernelDependencySolver.readKernelConfiguration(configPath: configPath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Tries the requested values, then computes missing direct dependencies if needed.
        # Example: if a direct USB_CAMERA request is removed, solve for the USB prerequisites.
        private def resolveKernelConfiguration(configPath : String,
                                               targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                               exact : Hash(String, String),
                                               preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                               used : Hash(String, String), catalog : KernelOptionCatalog? = nil,
                                               replacements = Hash(String, String).new, edits = Hash(String, String).new) : String
            calculation = Core::KernelCalculationOutput.new
            return calculateKernelConfiguration(configPath: configPath, targets: targets, exact: exact,
                                                preference: preference, catalog: catalog, replacements: replacements,
                                                edits: edits, used: used, calculation: calculation)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            if calculation
                calculation.finish
            end
        end

        # Checks the requested settings with Linux before searching for repairs.
        # Example: only options that olddefconfig leaves disabled enter the repair search.
        private def calculateKernelConfiguration(configPath : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                                 exact : Hash(String, String), preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                                 catalog : KernelOptionCatalog?, replacements : Hash(String, String),
                                                 edits : Hash(String, String), used : Hash(String, String), calculation : Core::KernelCalculationOutput) : String
            used.clear
            baseline = KernelDependencySolver.readKernelConfiguration(configPath: configPath)

            if targets.empty? && exact.empty? && edits.empty?
                return checkKernelCandidate(configPath: configPath, configuration: baseline, calculation: calculation)
            end

            architecture = kernelConfigurationArchitecture
            catalog ||= KernelOptionCatalog.new(root: kernelSourcesPath, architecture: architecture)
            targets, exact = KernelConfiguration.resolveRequirements(catalog: catalog, targets: targets, exact: exact,
                architecture: architecture, packages: kernelRequirementPackages, recorded: @neededKernelOptions, replacements: replacements, used: used)
            applyKernelEdits(targets: targets, exact: exact, edits: edits)
            changes = exact.dup

            (targets.keys | exact.keys).each do |name|
                if !changes.has_key?(name)
                    if preference.module? && catalog.modular?(name: name)
                        changes[name] = "m"
                    else
                        changes[name] = "y"
                    end
                end
            end

            if changes.values.includes?("m") && !changes.has_key?("MODULES")
                changes["MODULES"] = "y"
            end

            configuration = KernelConfiguration.applySettings(config: baseline, changes: changes)
            config = checkKernelCandidate(configPath: configPath, configuration: configuration, calculation: calculation)
            missing = KernelConfiguration.unmetSettings(config: config, targets: targets, exact: exact)

            if missing.empty?
                return config
            end

            return solveMissingKernelConfiguration(
                configPath: configPath,
                baseline: config,
                catalog: catalog,
                targets: targets,
                exact: exact,
                preference: preference,
                missing: missing,
                calculation: calculation
            )
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Repairs prerequisites of unmet options, growing the search only if validation exposes another requirement.
        # Example: FB_EFI brings in FB without reopening unrelated audio or networking choices.
        private def solveMissingKernelConfiguration(configPath : String, baseline : String,
                                                    catalog : KernelOptionCatalog,
                                                    targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                                    exact : Hash(String, String),
                                                    preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                                    missing : Hash(String, String),
                                                    calculation : Core::KernelCalculationOutput) : String
            baselineWithExact = KernelConfiguration.applySettings(config: baseline, changes: exact)
            baselineSettings = KernelDependencySolver.readKconfigTristates(configText: baselineWithExact)
            focus = missing.keys.to_set
            checked = Set(String).new
            verified = nil

            progress = ->(name : String, state : ISM::KernelDependencySolver::Default::KconfigTristate) do
                begin
                    calculation.update(symbol: name, value: state.toConfig)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

            loop do
                scope = focus.size

                verify = ->(candidate : String) do
                    begin
                        if checked.add?(kernelCandidateIdentity(configuration: candidate))
                            normalized = checkKernelCandidate(configPath: configPath, configuration: candidate, calculation: calculation)
                            remaining = KernelConfiguration.unmetSettings(config: normalized, targets: targets, exact: exact)

                            if remaining.empty?
                                verified = normalized
                            else
                                focus.concat(remaining.keys)
                            end

                            !verified.nil? || focus.size > scope
                        else
                            false
                        end
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end
                end

                solution = searchKernelCandidate(configPath: configPath, baseline: baselineWithExact,
                    baselineSettings: baselineSettings, catalog: catalog, targets: targets, exact: exact, focus: focus,
                    preference: preference, progress: progress, verify: verify)

                if verified
                    return verified.not_nil!
                end

                if !solution || focus.size == scope
                    break
                end
            end

            details = kernelConstraintDetails(catalog: catalog, symbols: missing.keys, exact: exact)
            message = Default::SelectedKconfigCouldNotSatisfyText % {missing.values.join("; ")}
            raise KernelConfiguration::ResolutionFailure.new(kind: KernelConfiguration::Default::FailureKind::UnmetRequirements,
                                                            message: message, details: details)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Identifies the effective settings independently of their position in the config.
        # Example: moving CONFIG_FB=y to the end does not create a new candidate.
        private def kernelCandidateIdentity(configuration : String) : String
            settings = KernelConfiguration.configValues(config: configuration)

            identity = String.build do |output|
                settings.keys.sort.each do |name|
                    output << name << '=' << settings[name] << '\n'
                end
            end

            return Digest::SHA256.hexdigest(identity)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Builds a solver catalog for the unmet options and their reachable prerequisites.
        # Example: a required MMC in this catalog keeps its existing enabled requirement.
        private def searchKernelCandidate(configPath : String, baseline : String, baselineSettings : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate),
                                          catalog : KernelOptionCatalog, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                          exact : Hash(String, String), focus : Set(String), preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                          progress : Proc(String, ISM::KernelDependencySolver::Default::KconfigTristate, Nil), verify : Proc(String, Bool)) : String?
            scalarSettings = exact.reject { |name, value| {"n", "m", "y"}.includes?(value) }
            features, fixed = catalog.solverInputs(names: focus.to_a, baseline: baselineSettings, scalarSettings: scalarSettings, exact: exact)
            solverTargets = kernelSolverTargets(features: features, targets: targets)

            if solverTargets.empty?
                return nil
            end

            deferred = fixed.keys.select { |name| name != "MODULES" && catalog.definitions.has_key?(name) }.to_set
            writeKernelConfiguration(configPath: configPath, configuration: baseline)
            return KernelDependencySolver.solveKernelConfig(features: features, requested: solverTargets,
                buildPreference: preference, configPath: configPath, fixedSettings: fixed, deferredSettings: deferred,
                progress: progress, accept: verify)
        rescue exception : ArgumentError
            message = Default::KernelSolverLimitationText % {exception.message}
            raise KernelConfiguration::ResolutionFailure.new(kind: KernelConfiguration::Default::FailureKind::SolverLimitation, message: message)
        end

        # Shows the visibility condition for each unmet symbol that has a writable prompt.
        private def kernelConstraintDetails(catalog : KernelOptionCatalog, symbols : Array(String), exact : Hash(String, String)) : Array(String)
            packages = kernelRequirementPackages
            details = Array(String).new

            symbols.each do |name|
                details << KernelConfiguration.requirementReference(name: name, packages: packages, recorded: @neededKernelOptions)
                conditions = catalog.promptConditions(name: name)

                if exact[name]? == "m" && !catalog.modular?(name: name)
                    details << (Default::KernelKconfigCannotModuleText % {name})
                elsif conditions
                    details << (Default::KernelKconfigConstraintText % {name, conditions})
                else
                    details << (Default::KernelKconfigHiddenText % {name})
                end
            end

            return details
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Selects requirements that have a writable feature in the solver catalog.
        # Example: a hidden symbol is still checked in the final Kconfig output.
        private def kernelSolverTargets(features : Array(KernelDependencySolver::KernelFeature),
                                        targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?)) : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?)
            selected = Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?).new

            features.each do |feature|
                symbolName = feature.name

                # A nil requirement means either module or built-in is acceptable.
                if feature.exactValue
                    selected[symbolName] = ISM::KernelDependencySolver::Default::KconfigTristate::Yes
                elsif targets.has_key?(symbolName)
                    requiredState = targets[symbolName]
                    selected[symbolName] = requiredState
                end
            end

            return selected
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Counts each candidate only after Linux has checked it successfully.
        # Example: pruning a symbol value in memory does not increase the count.
        private def checkKernelCandidate(configPath : String, configuration : String, calculation : Core::KernelCalculationOutput) : String
            calculation.update(symbol: "")
            result = normalizeKernelConfiguration(configPath: configPath, configuration: configuration)
            calculation.candidateChecked
            return result
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Asks the kernel's own tool to enforce dependencies, defaults and choices.
        # Example: olddefconfig updates the scratch .config and then ISM reads it back.
        private def normalizeKernelConfiguration(configPath : String, configuration : String) : String
            writeKernelConfiguration(configPath: configPath, configuration: configuration)
            runKernelConfigTarget(configPath: configPath, target: Settings::Default::KernelConfigTargets[:normalize])
            return KernelDependencySolver.readKernelConfiguration(configPath: configPath)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads the architecture using Settings' host/target selection.
        # Example: a build under a separate root uses that root's target architecture.
        def kernelConfigurationArchitecture : String
            return @settings.systemTargetArchitecture
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Captures Kconfig output and includes diagnostics if the command fails.
        # Example: a chroot sees its candidate under /tmp/ism.
        private def runKernelConfigTarget(configPath : String, target : String)
            configArgument = quoteKernelCommandPath(path: kernelPathForCommand(path: configPath))
            diagnostics = ""

            if target == Settings::Default::KernelConfigTargets[:normalize]
                diagnostics = "KCONFIG_WARN_UNKNOWN_SYMBOLS=1 "
            end

            command = "umask 022 && #{kernelMakeCommand} #{diagnostics}KCONFIG_CONFIG=#{configArgument} #{target}"
            path = quoteKernelCommandPath(path: kernelPathForCommand(path: kernelSourcesPath))
            errorOutput = IO::Memory.new
            process = runSystemCommand(command: command, asRoot: true, path: path,
                                       input: Process::Redirect::Close, output: Process::Redirect::Close, error: errorOutput)

            if !process.success?
                message = Default::KernelConfigurationTargetFailedText % {target, process.exit_code}
                detail = errorOutput.to_s.strip

                unless detail.empty?
                    message = "#{message}\n#{detail}"
                end

                raise IO::Error.new(message)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Builds the make prefix shared by config, clean and build operations.
        # Example: the configured x86_64 target supplies ARCH=x86_64 to all three.
        private def kernelMakeCommand : String
            architecture = kernelConfigurationArchitecture

            if !KernelDependencySolver::Default::KconfigPatterns::SymbolName.matches?(architecture)
                raise ArgumentError.new((ISM::CommandLine::Default::InvalidKernelTargetArchitectureText % {architecture}))
            end

            makeArchitecture = KernelOptionCatalog.makeArchitecture(architecture: architecture)
            return "make #{@settings.makeOptions} ARCH=#{makeArchitecture}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Translates a host-side target path into the pathname seen inside the chroot.
        # Example: /mnt/target/tmp/ism becomes /tmp/ism when running inside /mnt/target.
        private def kernelPathForCommand(path : String) : String
            if targetSystemInformation.handleChroot && @settings.rootPath != "/"
                root = ::Path[File.expand_path(@settings.rootPath)].normalize.to_s
                absolutePath = File.expand_path(path)

                if root == "/"
                    return absolutePath
                end

                if !absolutePath.starts_with?("#{root}/")
                    raise ArgumentError.new((ISM::CommandLine::Default::KernelPathIsOutsideTheTargetRootText % {path}))
                end

                return absolutePath.lchop(root)
            end

            return path
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Quotes a file path for ISM's shell command runner.
        # Example: a directory containing spaces stays a single argument.
        private def quoteKernelCommandPath(path : String) : String
            return "'#{path.gsub("'") { "'\\''" }}'"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def runKernelSteps(stage : String, steps : Array(Tuple(String, String)), publishing : Bool = false)
            directory = File.join(@settings.rootPath, Path::LogsDirectory)

            unless Dir.exists?(directory)
                createSystemDirectory(directory)
            end
            log = File.tempfile("kernel-#{mainKernelVersion}-#{stage}-", ".log", dir: directory)
            path = quoteKernelCommandPath(path: kernelPathForCommand(path: kernelSourcesPath))
            output = IO::MultiWriter.new(STDOUT, log)
            errors = IO::MultiWriter.new(STDERR, log)
            restore = publishing && !systemAccessNeedsRestore && targetSystemInformation.handleChroot

            if restore
                Core::Security.unlockSystemAccess(self)
            end
            steps.each do |phase, command|
                Core::Notification.runningProcess(phase)
                log.puts "\n#{phase} in #{kernelSourcesPath}\n#{command}"
                log.flush
                status = runSystemCommand(command: command, asRoot: true, path: path, output: output, error: errors)
                log.puts "\nProcess status: #{status}"
                log.flush
                unless status.success?
                    if restore
                        Core::Security.restoreSystemAccess(self)
                    end
                    Core::Notification.error(message: "#{phase} failed (process status #{status}).", error: nil,
                                             title: "Kernel #{mainKernelVersion} error", logPath: log.path)
                    exitProgram(code: Core::ExitCode::ExternalCommandFailure)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            if restore
                Core::Security.restoreSystemAccess(self)
            end
            log.try &.close
        end

        def buildKernel
            makeCommand = kernelMakeCommand
            runKernelSteps("build", [{"Preparing kernel modules", "#{makeCommand} modules_prepare"},
                                     {"Compiling the kernel", makeCommand}])
            rescue exception
                ISM::Error.report(exception)
        end

        def installKernel
            bootDirectory = File.join(@settings.rootPath, "boot")
            release = kernelOutput("kernelrelease")
            image = kernelOutput("image_name")
            source = selectedKernel
            Component::Kernel.verify(source, release, image)
            imagePath = File.join(kernelSourcesPath, image)

            unless File.file?(imagePath) && File.size(imagePath) > 0 && File.realpath(imagePath).starts_with?(File.realpath(kernelSourcesPath).chomp('/') + "/")
                raise IO::Error.new("Missing kernel image #{image}")
            end
            owner = releaseOwner(release)
            target = File.join(bootDirectory, "vmlinuz-#{release}")
            modules = File.join(@settings.rootPath, "lib/modules", release)

            if File.exists?(owner)
                unless File.read(owner).strip == source.fullVersionName
                    raise IO::Error.new("Kernel release already owned: #{release}")
                end
            elsif [target, modules, File.join(bootDirectory,"System.map-#{release}"), File.join(bootDirectory,"config-#{release}")].any? { |path| File.info?(path, follow_symlinks: false) }
                raise IO::Error.new("Unmanaged kernel release #{release}. Choose another local version.")
            end
            if @settings.rootPath != "/" && !targetSystemInformation.handleChroot
                raise IO::Error.new("Kernel publication requires the target chroot.")
            end
            saveKernelValue(owner, source.fullVersionName)
            steps = [{"Installing kernel modules", "#{kernelMakeCommand} modules_install"}]
            { {"System.map", "System.map"}, {".config", "config"}, {image, "vmlinuz"} }.each do |pair|
                input, prefix = pair
                from = quoteKernelCommandPath(input)
                to = quoteKernelCommandPath(kernelPathForCommand(File.join(bootDirectory, "#{prefix}-#{release}")))
                # Copy to the destination filesystem before replacing each directory entry.
                operation = "set -e; tmp=$(mktemp -- #{to}.XXXXXXXX); trap 'rm -f -- \"$tmp\"' EXIT; install -m 0644 -- #{from} \"$tmp\"; cmp -s -- #{from} \"$tmp\"; mv -fT -- \"$tmp\" #{to}"
                steps << {"Installing #{prefix}-#{release}", "bash -c #{quoteKernelCommandPath(operation)}"}
            end
            runKernelSteps("install", steps, publishing: true)
            if File.read(kernelConfigPath).lines.includes?("CONFIG_MODULES=y") && !Dir.exists?(modules)
                raise IO::Error.new("Missing kernel modules for #{release}")
            end
            saveKernelValue(releaseRecord, release)
            Component::Bootloader.review(release)
            @registry.reboot(source, release)

            rescue exception
                ISM::Error.report(exception)
        end

        private def kernelOutput(target : String)
            capture = IO::Memory.new
            path = quoteKernelCommandPath(kernelPathForCommand(kernelSourcesPath))
            status = runSystemCommand(command: "#{kernelMakeCommand} -s --no-print-directory #{target}", asRoot: true, path: path, output: capture)

            unless status.success?
                raise IO::Error.new("Kernel query failed for #{target}")
            end
            capture.to_s.strip
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def releaseRecord
            File.join(@settings.rootPath, Path::SettingsDirectory, "kernel-release-#{Digest::SHA256.hexdigest(selectedKernel(identityOnly: true).fullVersionName)}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def releaseOwner(release)
            File.join(@settings.rootPath, Path::SettingsDirectory, "kernel-owner-#{Digest::SHA256.hexdigest(release)}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def saveKernelValue(path, value)
            File.tempfile("kernel", dir: File.dirname(path)) do |tmp|
                tmp.puts value
                tmp.close
                File.rename(tmp.path, path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def publishedRelease
            path = releaseRecord

            unless File.file?(path)
                return mainKernelVersion
            end
            value = File.read(path).strip

            unless Component::Kernel::Release.matches?(value)
                raise IO::Error.new("Invalid kernel release record")
            end
            value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def mainKernelName : String
            return selectedKernel(identityOnly: true).versionName.downcase
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def mainKernelVersion : String
            return selectedKernel(identityOnly: true).version
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelSourcesPath : String
            return "#{File.join(@settings.rootPath, KernelHeaders::Default::SourcesDirectory, mainKernelName)}/"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelConfigPath : String
            return File.join(kernelSourcesPath, ".config")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
