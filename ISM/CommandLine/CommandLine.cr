module ISM

    class CommandLine

        module Default

            InstalledRemovalNoMatch = "No installed software matches %s."
            InstalledRemovalAmbiguous = "%s matches multiple installed versions: %s. Specify the port and version."
            InstalledRemovalRequired = "%s still requires %s. Removing the selected software would leave it unmet."
            InstalledRemovalMissingDependency = "%s requires %s, but the installed records do not contain a matching version and options."
            InstalledRemovalMissingChoice = "%s has no saved dependency choice for %s."
            InstalledRemovalMissingFavourite = "The installed record for favourite %s is missing."
            InstalledRemovalConfiguredComponent = "%s is a configured system component and cannot be removed."
            InstalledRemovalNoRoots = "No installed favourites or configured system components are available to calculate cleanup."


            FailedToLoadSettingsFilesFromText = "Failed to load settings files from %s"
            ExecutionFailureTitle = "Execution failure"
            FunctionExecutionFailure = "Failed to execute the function"
            InvalidBuildWorkspaceText = "Invalid build workspace path %s."
            InvalidInstalledPathText = "Invalid installed path: %s"
            InstalledPathIsOutsideTheTargetRootText = "Installed path is outside the target root: %s"
            ExclusiveOptionsConflictPrefix = "%s requires mutually exclusive options: %s"
            InstalledSoftwareRequirementSuffix = "%s (required by installed %s)"
            KernelSourcesAreMissingUnmetRequirementsText = "Kernel sources are missing. Unmet requirements: %s"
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
            KernelReplacementSection = "REPLACEMENTS"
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
            TransferredSymlinkRecordTemporaryPrefix = ".ism-information-"

            Title = "Ingenius System Manager"
            Name = "ism"
            SystemCallErrorNotificationHelp = "#{Default::Name.capitalize} reported this error because the script could not run a system command successfully. Either the script or the command may need to be fixed."
            CompilationWaitingText = "Compiling the requested task"
            CalculationWaitingText = "Checking dependency tree"
            SynchronizationWaitingText = "Synchronization with the online database"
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

            Options = [ ISM::Option::Version.new,
                        ISM::Option::Software.new,
                        ISM::Option::System.new,
                        ISM::Option::Port.new,
                        ISM::Option::Security.new,
                        ISM::Option::Settings.new,
                        ISM::Option::Tools.new]
        end

        getter systemInformation : CommandLine::SystemInformation
        property requestedSoftwares : Array(Software::Information)
        @neededKernelOptions : Array(ISM::NeededKernelOption)
        setter softwarePlannedForInstallation : Array(Software::Information)
        getter options : Array(CommandLine::Option)
        property systemAccessNeedsRestore : Bool = false
        getter readOnly : Bool = false
        getter settings : CommandLine::Settings
        getter components : Array(Software::Information)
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
        @installationProcess : Process?
        @shutdownSignal : Signal?
        @temporaryKernelConfigs = Set(String).new
        @calculationTerminal : Bool
        @softwareCalculation : Core::SoftwareCalculationOutput?
        @pendingSoftwareInstallations = Set(String).new

        def initialize
            @systemInformation = CommandLine::SystemInformation.new
            @requestedSoftwares = Array(Software::Information).new
            @neededKernelOptions = Array(ISM::NeededKernelOption).new
            @softwarePlannedForInstallation = Array(Software::Information).new
            @calculationStartingTime = nil
            @frameIndex = 0
            @calculationTitle = ""
            @calculationFrameVisible = false
            @calculationTerminal = STDOUT.tty?
            @options = Default::Options
            @settings = CommandLine::Settings.new
            @components = Array(Software::Information).new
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

        # Finds the action selected by the declared command names or their short aliases.
        # An unmatched nested argument may use a legacy positional writer route.
        def operationOption(arguments : Array(String)) : CommandLine::Option?
            options = @options
            option = nil

            arguments.each do |argument|
                option = options.find do |candidate|
                    candidate.shortText == argument || candidate.longText == argument
                end

                if !option || option.options.empty?
                    return option
                end

                options = option.options
            end

            return option
        end

        # Lists the shared files each read-only action needs while it runs.
        def readOperationResources(option : CommandLine::Option?) : Array(Core::OperationGuard::Default::Resource)?
            case option
            when ISM::Option::Software::Search, ISM::Option::System::Component::List
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Installed]
            when ISM::Option::Port::Search
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Settings::Show
                return [ISM::Core::OperationGuard::Default::Resource::Settings]
            when ISM::Option::Security::Keyring::List
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Keyring]
            when ISM::Option::System::Kernel::Search
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Kernel]
            when ISM::Option::Version::Show
                return [ISM::Core::OperationGuard::Default::Resource::Version]
            end

            return nil
        end

        # All writers share the host guard. These resources also exclude affected readers.
        def writeOperationResources(option : CommandLine::Option?, arguments : Array(String)) : Array(ISM::Core::OperationGuard::Default::Resource)
            firstArgument = arguments.first?

            if firstArgument == ISM::Option::Settings::Default::ShortText || firstArgument == ISM::Option::Settings::Default::LongText
                return [ISM::Core::OperationGuard::Default::Resource::Settings]
            end

            case option
            when ISM::Option::Port::Open
                return [ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Keyring]
            when ISM::Option::Port::Close, ISM::Option::Port::Synchronize,
                 ISM::Option::Software::EnableOption, ISM::Option::Software::DisableOption,
                 ISM::Option::Software::SelectDependency, ISM::Option::Software::AddPatch,
                 ISM::Option::Software::DeletePatch, ISM::Option::System::Component::Activate,
                 ISM::Option::System::Component::Desactivate, ISM::Option::System::Component::Setup,
                 ISM::Option::System::Component::SetupAll
                return [ISM::Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Software::Install, ISM::Option::Software::Update,
                 ISM::Option::Software::Uninstall, ISM::Option::Software::Clean,
                 ISM::Option::System::Kernel::Change
                return [ISM::Core::OperationGuard::Default::Resource::Kernel]
            when ISM::Option::Security::LockSystem, ISM::Option::Security::UnlockSystem
                return Array(ISM::Core::OperationGuard::Default::Resource).new
            when ISM::Option::Security::Keyring::Add, ISM::Option::Security::Keyring::Delete
                return [ISM::Core::OperationGuard::Default::Resource::Keyring]
            when ISM::Option::Version::Switch
                return ISM::Core::OperationGuard::Default::Resource.values.reject { |entry| entry.installed? }
            else
                # Legacy positional writer routes may update catalogue entries.
                return ISM::Core::OperationGuard::Default::Resource.values.reject { |entry| entry.installed? }
            end
        end

        # Loads only the files used by a query. Missing databases have no entries yet.
        def startReadOnly(option : CommandLine::Option)
            @readOnly = true

            if !option.is_a?(ISM::Option::Version::Show)
                @settings = Settings.loadConfiguration
            end

            case option
            when ISM::Option::Software::Search, ISM::Option::System::Component::List
                loadReadOnlySoftwareDatabases
            when ISM::Option::Port::Search
                if Dir.exists?(File.join(@settings.rootPath, Path::PortsDirectory))
                    loadPortsDatabase
                end
            end

            if option.is_a?(ISM::Option::System::Component::List)
                @systemInformation = SystemInformation.loadConfiguration(createMissing: false)
            end

            checkEnteredArguments
        end

        private def loadReadOnlySoftwareDatabases
            if Dir.exists?(File.join(@settings.rootPath, Path::SoftwaresDirectory))
                loadSoftwareDatabase
            end

            if Dir.exists?(File.join(@settings.rootPath, Path::InstalledSoftwaresDirectory))
                loadInstalledSoftwareDatabase
            end

            loadPendingSoftwareInstallations
            @installedSoftwares.reject! do |software|
                @pendingSoftwareInstallations.includes?(software.fullVersionName)
            end

            if Dir.exists?(File.join(@settings.rootPath, Path::PortsDirectory))
                loadPortsDatabase
            end
        end

        def start
            loadSettingsFiles
            loadSystemInformationFile
            loadBaseDirectories
            loadKernelOptionDatabase
            loadNeededKernelOptions
            loadSoftwareDatabase
            loadInstalledSoftwareDatabase
            loadPendingSoftwareInstallations
            loadPortsDatabase
            loadMirrorsDatabase
            loadFavouriteGroupsDatabase
            checkEnteredArguments

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "start",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
                        targetedPath += "/#{dir}"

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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "createSystemDirectory",
                                errorTitle: "Execution failure",
                                error: "Failed to create system directory #{path}",
                                exception: exception)
        end

        def loadSettingsFiles
            settingsPath = "#{@settings.rootPath}#{Path::SettingsDirectory}"

            createSystemDirectory(settingsPath)

            @settings = CommandLine::Settings.loadConfiguration
            @mirrorsSettings = CommandLine::MirrorsSettings.loadConfiguration

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadSettingsFiles",
                                errorTitle: "Execution failure",
                                error: (ISM::CommandLine::Default::FailedToLoadSettingsFilesFromText % {settingsPath}),
                                exception: exception)
        end

        def loadSystemInformationFile
            systemInformationPath = "#{@settings.rootPath}#{Path::SettingsDirectory}"

            createSystemDirectory(systemInformationPath)

            @systemInformation = CommandLine::SystemInformation.loadConfiguration

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadSystemInformationFile",
                                errorTitle: "Execution failure",
                                error: "Failed to load system information file from #{systemInformationPath}",
                                exception: exception)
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
                        "#{@settings.rootPath}#{Path::FavouriteGroupsDirectory}",
                        "#{@settings.rootPath}#{Path::InstalledSoftwaresDirectory}"]

            pathList.each do |path|
                if !Dir.exists?(path)
                    createSystemDirectory(path)
                end
            end
        end

        def loadNeededKernelOptions
            path = @settings.rootPath+Path::NeededKernelOptionsDirectory

            neededKernelOptions = Dir.children(path).select { |filename| filename.ends_with?(".inf") }

            @neededKernelOptions.clear

            neededKernelOptions.each do |option|

                @neededKernelOptions << readSavedKernelOption(path: File.join(path, option))

            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadNeededKernelOptions",
                                errorTitle: "Execution failure",
                                error: "Failed to load needed kernel option files from #{path}",
                                exception: exception)
        end

        # Reports malformed saved options with their file path instead of using an empty option.
        private def readSavedKernelOption(path : String) : NeededKernelOption
            return NeededKernelOption.readData(path)
        rescue exception
            raise IO::Error.new(Default::KernelOptionFileReadFailureText % {path, exception.message})
        end

        private def loadKernelOptionDatabase
            path = @settings.rootPath+Path::KernelOptionsDirectory

            kernelDirectories = Dir.children(path)

            kernelDirectories.each do |kernelDirectory|

                kernelOptionFiles = Dir.children("#{path}/#{kernelDirectory}")

                availableKernel = ISM::AvailableKernel.new(kernelDirectory)

                kernelOptionFiles.each do |kernelOptionFile|
                    next unless kernelOptionFile.ends_with?(".inf")
                    availableKernel.options << ISM::KernelOption.loadConfiguration("#{path}/#{kernelDirectory}/#{kernelOptionFile}")
                end

                @availableKernels << availableKernel

            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadKernelOptionDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to load kernel option database from #{path}",
                                exception: exception)
        end

        private def loadSoftware(port : String, name : String, version : String) : Software::Information
            software = Software::Information.loadConfiguration(  @settings.rootPath +
                                                                    Path::SoftwaresDirectory +
                                                                    port + "/" +
                                                                    name + "/" +
                                                                    version + "/" +
                                                                    Filename::Information)

            settingsFilePath = "#{@settings.rootPath}#{Path::SettingsSoftwaresDirectory}#{port}/#{name}/#{version}/#{Filename::SoftwareSettings}"

            if File.exists?(settingsFilePath)

                softwareSettings = Software::Information.loadConfiguration(settingsFilePath)

                softwareSettings.options.each do |option|


                    if software.optionExist(option.name)
                        case option.active
                        when true
                            software.enableOption(option.name)
                        when false
                            software.disableOption(option.name)
                        end
                    end

                end

                software.uniqueDependencies = softwareSettings.uniqueDependencies
                software.uniqueOptions = softwareSettings.uniqueOptions
                software.selectedDependencies = softwareSettings.selectedDependencies

            end

            return software

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadSoftware",
                                errorTitle: "Execution failure",
                                error: "Failed to load the software @#{port}:#{name}-#{version}",
                                exception: exception)
        end

        def loadSoftwareDatabase
            path = "#{@settings.rootPath}#{Path::SoftwaresDirectory}"

            portDirectories = Dir.children(path)

            portDirectories.each do |portDirectory|
                if portDirectory.starts_with?(ISM::Port::Default::OpeningDirectoryPrefix)
                    next
                end

                portSoftwareDirectories = Dir.children("#{path}#{portDirectory}").reject!(&.starts_with?(".git"))

                portSoftwareDirectories.each do |softwareDirectory|
                    versionDirectories = Dir.children("#{path}#{portDirectory}/#{softwareDirectory}")
                    softwaresInformations = Array(Software::Information).new

                    versionDirectories.each do |versionDirectory|

                        loadedSoftware = loadSoftware(portDirectory,softwareDirectory,versionDirectory)
                        softwaresInformations << loadedSoftware

                        if loadedSoftware.type == "ComponentSoftware"
                            @components << loadedSoftware
                        end

                    end

                    @softwares << ISM::AvailableSoftware.new(portDirectory, softwareDirectory, softwaresInformations)

                end

            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadSoftwareDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to load software database from #{path}",
                                exception: exception)
        end

        def loadPortsDatabase
            path = "#{@settings.rootPath}#{Path::PortsDirectory}"

            portsFiles = Dir.children(path).select { |filename| filename.ends_with?(".inf") }

            portsFiles.each do |portFile|
                path = ISM::Port.filePath(portFile.rchop(".inf"))
                @ports << ISM::Port.loadConfiguration(path)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadPortsDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadMirrorsDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def loadFavouriteGroupsDatabase
            path = "#{@settings.rootPath}#{Path::FavouriteGroupsDirectory}"

            favouriteGroupsFiles = Dir.children(path).select { |filename| filename.ends_with?(".inf") }

            if favouriteGroupsFiles.size == 0
                @favouriteGroups << ISM::FavouriteGroup.loadConfiguration
            else
                favouriteGroupsFiles.each do |favouriteGroupFile|
                    path = ISM::FavouriteGroup.filePath(favouriteGroupFile.rchop(".inf"))
                    @favouriteGroups << ISM::FavouriteGroup.loadConfiguration(path)
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadFavouriteGroupsDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def loadInstalledSoftware(port : String, name : String, version : String) : Software::Information
            begin
                return Software::Information.loadConfiguration(  @settings.rootPath +
                                                                    Path::InstalledSoftwaresDirectory +
                                                                    port + "/" +
                                                                    name + "/" +
                                                                    version + "/" +
                                                                    Filename::Information)
            rescue
                return Software::Information.new
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadInstalledSoftware",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def loadInstalledSoftwareDatabase
            path = "#{@settings.rootPath}#{Path::InstalledSoftwaresDirectory}"

            portDirectories = Dir.children(path)

            portDirectories.each do |portDirectory|
                portSoftwareDirectories = Dir.children("#{path}#{portDirectory}")

                portSoftwareDirectories.each do |softwareDirectory|
                    versionDirectories = Dir.children(  "#{path}#{portDirectory}/#{softwareDirectory}")

                    versionDirectories.each do |versionDirectory|

                        @installedSoftwares << loadInstalledSoftware(portDirectory, softwareDirectory, versionDirectory)

                    end

                end

            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "loadInstalledSoftwareDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Loads markers left by interrupted installs before dependency calculation.
        def loadPendingSoftwareInstallations
            @pendingSoftwareInstallations.clear
            directory = pendingSoftwareInstallationsDirectory

            if Dir.exists?(directory)
                Dir.each_child(directory) do |filename|
                    if Default::PendingInstallationFilename.matches?(filename)
                        @pendingSoftwareInstallations << File.read(File.join(directory, filename))
                    end
                end
            end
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
                temporary.close
                updateInstalledRecords do
                    File.rename(temporary.path, pendingSoftwareInstallationPath(identity: identity))
                    @pendingSoftwareInstallations << identity
                end
            ensure
                temporary.close
                File.delete?(temporary.path)
            end
        end

        # Clears the marker only after install, kernel requirement recording and cleanup succeed.
        def finishSoftwareInstallation(software : Software::Information)
            identity = software.fullVersionName
            updateInstalledRecords do
                File.delete(pendingSoftwareInstallationPath(identity: identity))
                @pendingSoftwareInstallations.delete(identity)
            end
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
        end

        private def pendingSoftwareInstallationsDirectory : String
            return File.join(@settings.rootPath, Path::PendingInstallationsDirectory)
        end

        private def pendingSoftwareInstallationPath(identity : String) : String
            return File.join(pendingSoftwareInstallationsDirectory, Digest::SHA256.hexdigest(identity))
        end

        def selectedKernel : Software::Information
            if File.exists?("#{Ism.settings.rootPath}#{Path::SettingsDirectory}#{Filename::SelectedKernel}")
                return Software::Information.loadConfiguration("#{Ism.settings.rootPath}#{Path::SettingsDirectory}#{Filename::SelectedKernel}")
            else
                return Software::Information.new
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "selectedKernel",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def kernelIsSelected
            return selectedKernel.isValid

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "kernelIsSelected",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def reportMissingDependency(missingDependency : Software::Information, relatedSoftware : Software::Information)
            @unavailableDependencySignals.push([relatedSoftware, missingDependency])

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "reportMissingDependency",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Saves installed file ownership and checksums with the package record.
        # Example: a completed install writes its file records into Information.inf.
        def addInstalledSoftware(softwareInformation : Software::Information,
                                 installedFiles : Array(Software::Information::InstalledFile) = Array(Software::Information::InstalledFile).new,
                                 transferredSymlinks : Set(String) = Set(String).new)
            softwareInformation.installedFiles = installedFiles
            updateInstalledRecords do
                softwareInformation.writeConfiguration(softwareInformation.installedFilePath)
                removeTransferredSymlinkOwners(software: softwareInformation, paths: transferredSymlinks)
                @installedSoftwares.reject! { |installed| installed.fullVersionName == softwareInformation.fullVersionName }
                @installedSoftwares << softwareInformation
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "addInstalledSoftware",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Removes the old claims after the new owner records the installed symlinks.
        private def removeTransferredSymlinkOwners(software : Software::Information, paths : Set(String))
            return if paths.empty?

            recordedPaths = software.installedFilePaths.to_set
            @installedSoftwares.each do |previous|
                next unless previous.fullName == software.fullName && previous.fullVersionName != software.fullVersionName

                remaining = previous.installedFiles.reject do |file|
                    paths.includes?(file.path) && recordedPaths.includes?(file.path)
                end
                next if remaining.size == previous.installedFiles.size

                recordPath = previous.installedFilePath
                temporaryPath = File.tempname(ISM::CommandLine::Default::TransferredSymlinkRecordTemporaryPrefix, nil, dir: File.dirname(recordPath))
                oldFiles = previous.installedFiles
                begin
                    previous.installedFiles = remaining
                    previous.writeConfiguration(temporaryPath)
                    File.chmod(temporaryPath, File.info(recordPath).permissions)
                    File.rename(temporaryPath, recordPath)
                rescue exception
                    previous.installedFiles = oldFiles
                    raise exception
                ensure
                    File.delete?(temporaryPath)
                end
            end
        end

        def addSoftwareToFavouriteGroup(fullVersionName : String, favouriteGroupName = FavouriteGroup::Default::Name)
            path = ISM::FavouriteGroup.filePath(favouriteGroupName)

            favouriteGroup = ISM::FavouriteGroup.loadConfiguration(path)
            favouriteGroup.softwares = favouriteGroup.softwares | [fullVersionName]
            favouriteGroup.writeConfiguration

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "addSoftwareToFavouriteGroup",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def removeSoftwareToFavouriteGroup(fullVersionName : String, favouriteGroupName = FavouriteGroup::Default::Name)
            path = ISM::FavouriteGroup.filePath(favouriteGroupName)

            if File.exists?(path)
                favouriteGroup = ISM::FavouriteGroup.loadConfiguration(path)
                favouriteGroup.softwares.delete(fullVersionName)
                favouriteGroup.writeConfiguration
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "removeSoftwareToFavouriteGroup",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "uninstallSoftwares",
                                errorTitle: ISM::CommandLine::Default::ExecutionFailureTitle,
                                error: ISM::CommandLine::Default::FunctionExecutionFailure,
                                exception: exception)
        end

        # Reuses uninstall ownership checks while retaining every path recorded by the incoming installation.
        def removeObsoleteInstalledPaths(software : Software::Information,
                                         installedFiles : Array(Software::Information::InstalledFile), privileged : Bool) : Bool
            recordPath = software.installedFilePath
            return false unless File.exists?(recordPath)

            previous = Software::Information.loadConfiguration(path: recordPath)
            oldPaths = previous.installedFilePaths.to_set
            newPaths = installedFiles.map(&.path).to_set
            return false if (oldPaths - newPaths).empty?

            root = File.realpath(@settings.rootPath)
            ISM::Core::Security.runAsSuperUser(validCondition: privileged) do
                paths = planUninstallPaths(packages: [previous], retainedFilePaths: newPaths).first
                mountGuard = ISM::Software::SecurityMetadata::MountGuard.new(root)
                paths.each { |path| mountGuard.checkDestination(path: path) }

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
                return !paths.empty?
            end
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

            packages.each_with_index do |software, index|
                software.installedFiles.each do |file|
                    resolvedPaths.fetch(file.path) do
                        resolvedPaths[file.path] = resolveUninstallPath(root: root, recordedPath: file.path)
                    end

                    if path = resolvedPaths[file.path]
                        if !retainedPaths.includes?(path)
                            lastOwners[path] = index
                        end
                    end
                end
            end

            lastOwners.each do |path, index|
                plan[index] << path
            end

            return plan
        end

        # Resolves parent directories within the target root without following the final entry.
        # Example: a dangling symlink can be removed without opening its target.
        private def resolveUninstallPath(root : String, recordedPath : String) : String?
            if !recordedPath.starts_with?('/') || recordedPath.split('/').includes?("..")
                raise ArgumentError.new((ISM::CommandLine::Default::InvalidInstalledPathText % {recordedPath}))
            end

            path = File.expand_path(recordedPath.lchop('/'), root)

            if path == root
                return nil
            end

            parent = File.realpath(File.dirname(path))
            prefix = root.rstrip('/') + "/"

            if parent != root && !parent.starts_with?(prefix)
                raise ArgumentError.new((ISM::CommandLine::Default::InstalledPathIsOutsideTheTargetRootText % {recordedPath}))
            end

            return File.join(parent, File.basename(path))

            rescue File::NotFoundError
                return nil
        end

        # Removes one package's files before deleting its installation record.
        # Example: a failed unlink leaves that package's record available for retry.
        private def uninstallRecordedSoftware(software : Software::Information, paths : Array(String),
                                             directories : Set(String), index : Int32, total : Int32)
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
                    end
                end
            end

            @installedSoftwares.reject! { |installed| installed.fullVersionName == software.fullVersionName }
            @favouriteGroups.each do |group|
                if group.softwares.includes?(software.fullVersionName)
                    group.softwares.delete(software.fullVersionName)
                    group.writeConfiguration(path: FavouriteGroup.filePath(group.name))
                end
            end
            ISM::Core::Notification.softwareUninstallationCompleted(index: index, limit: total, port: software.port, name: software.name, version: software.version)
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
        end

        def softwareAnyVersionInstalled(fullName : String) : Bool

            @installedSoftwares.each do |installedSoftware|

                if fullName == installedSoftware.fullName && !installedSoftware.passEnabled
                    return true
                end

            end

            return false

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "softwareAnyVersionInstalled",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwareIsRequestedSoftware(software : Software::Information) : Bool
            return @requestedSoftwares.any? { |entry| entry.fullVersionName == software.fullVersionName}

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "softwareIsRequestedSoftware",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
            return installedOptions == requestedOptions
        end

        def softwareIsInstalled(software : Software::Information) : Bool
            if !@pendingSoftwareInstallations.empty? && @pendingSoftwareInstallations.includes?(software.fullVersionName)
                return false
            end

            installedOne = Software::Information.new

            if File.exists?(software.installedFilePath)
                installedOne = Software::Information.loadConfiguration(software.installedFilePath)
            end

            alreadyInstalled = installedOne.isValid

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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "softwareIsInstalled",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwaresAreCodependent(software1 : Software::Information, software2 : Software::Information) : Bool
            return software1.allowCodependencies.includes?(software2.fullName) && software2.allowCodependencies.includes?(software1.fullName) && !software1.passEnabled && !software2.passEnabled

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "softwaresAreCodependent",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        private def getSoftwareStatus(software : Software::Information) : Symbol
            if software.passEnabled
                return softwareIsInstalled(software) ? :rebuild : :buildingPhase
            end

            installed = @installedSoftwares.select do |entry|
                entry.fullName == software.fullName && !entry.passEnabled &&
                    !@pendingSoftwareInstallations.includes?(entry.fullVersionName)
            end

            sameVersion = installed.find { |entry| entry.version == software.version }

            if sameVersion
                installedOptions = sameVersion.options.select { |option| option.active }.map { |option| option.name }.sort
                requestedOptions = software.options.select { |option| option.active }.map { |option| option.name }.sort
                return installedOptions == requestedOptions ? :rebuild : :optionUpdate
            end

            latest = installed.max_by? { |entry| SemanticVersion.parse(entry.version) }

            if latest
                if SemanticVersion.parse(software.version) > SemanticVersion.parse(latest.version)
                    return :update
                end

                return :additionalVersion
            end

            return :new

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getSoftwareStatus",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def getAvailableSoftware(userEntry : String) : ISM::AvailableSoftware
            @softwares.each do |software|
                if userEntry.downcase.includes?(software.fullName.downcase) && userEntry.size == software.fullName.size
                    return software
                else
                    software.versions.each do |version|
                        if userEntry.downcase == version.fullName.downcase || userEntry.downcase == version.fullVersionName.downcase
                            return software
                        end
                    end
                end
            end

            return ISM::AvailableSoftware.new

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getAvailableSoftware",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def getSoftwareInformation(userEntry : String, allowSearchByNameOnly = false, searchComponentsOnly = false) : Software::Information
            entry = String.new
            matches = Array(String).new
            result = Software::Information.new

            if allowSearchByNameOnly

                if searchComponentsOnly
                    #For now, by default, we can search only component by fullName or name, not by fullVersionName
                    @components.each do |component|
                        if component.name.downcase == userEntry.downcase
                            matches.push(component.fullName)
                        end
                    end

                else

                    #Check first if the user entry if by name only or version name, and if it is valid
                    @softwares.each do |availableSoftware|

                        #Check if the user request a specific version or not
                        if availableSoftware.name.downcase == userEntry.downcase
                            matches.push(availableSoftware.fullName)
                        else
                            availableSoftware.versions.each do |software|
                                if software.versionName.downcase == userEntry.downcase
                                    matches.push(software.fullVersionName)
                                end
                            end
                        end
                    end

                end
            end

            #There are more than one match, the user need to specify a port (Ambiguous)
            if matches.size > 1
                ISM::Core::Notification.ambiguousSearch(matches)
                exitProgram
            end

            #If there is only one match, it mean the user enter by name only, we record the fullName
            if !matches.empty? && matches.size == 1
                entry = matches[0]
            end

            if entry == ""
                entry = userEntry
            end

            if searchComponentsOnly
                @components.each do |component|
                    if component.fullName.downcase == entry.downcase

                        return loadSoftware(component.port, component.name, component.version)

                    end
                end
            else
                availableSoftware = getAvailableSoftware(entry)
                versions = availableSoftware.versions

                if !versions.empty?

                    versions.each do |software|
                        if software.fullVersionName.downcase == entry.downcase

                            result = loadSoftware(software.port, software.name, software.version)

                            break
                        end
                    end

                    if !result.isValid
                        return availableSoftware.greatestVersion
                    end
                end
            end

            #No match found
            return result

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getSoftwareInformation",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwareIsGreatestVersion(information : Software::Information)
            @softwares.each do |availableSoftware|
                software = availableSoftware.greatestVersion

                if information.fullName == software.fullName && SemanticVersion.parse(information.version) >= SemanticVersion.parse(software.version)
                    return true
                end
            end

            return false
        end

        private def checkEnteredArguments
            matchingOption = false

            terminalTitleArguments = (ARGV.empty? ? "" : ARGV.join(" "))
            setTerminalTitle("#{Default::Name.capitalize} #{terminalTitleArguments}")

            if ARGV.empty?
                matchingOption = true
                ISM::Option::Help.new.start
                resetTerminalTitle
            else
                @options.each_with_index do |argument, index|

                    if ARGV[0] == argument.shortText || ARGV[0] == argument.longText
                        matchingOption = true
                        @options[index].start
                        resetTerminalTitle
                        break
                    end

                end
            end

            if !matchingOption
                ISM::Core::Notification.unknownArgumentError
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "checkEnteredArguments",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        # Restarts the sweep so the next call can draw immediately.
        # Example: a new calculation starts its highlight at the first character.
        def resetCalculationAnimation
            @calculationStartingTime = nil
            @frameIndex = 0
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "playCalculationAnimation",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "cleanCalculationAnimation",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        def getRequestedSoftwares(list : Array(String), allowSearchByNameOnly = false) : Array(Software::Information)
            softwaresList = Array(Software::Information).new

            list.each do |entry|
                software = getSoftwareInformation(entry, allowSearchByNameOnly)

                if software.isValid
                    softwaresList << software
                end
            end

            return softwaresList

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequestedSoftwares",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def setTerminalTitle(title : String)
            if @initialTerminalTitle == ""
                @initialTerminalTitle= "\e"
            end
            STDOUT << "\e]0; #{title}\e\\"

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "setTerminalTitle",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def resetTerminalTitle
            setTerminalTitle(@initialTerminalTitle)

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "resetTerminalTitle",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Converts catchable termination signals into normal exit hooks.
        # Example: Ctrl+C preserves status 130 and restores the dependency display.
        def installEmergencyCleanup
            at_exit { emergencyCleanup }

            [Signal::INT, Signal::TERM, Signal::HUP].each do |signal|
                signal.trap do |received|
                    if @shutdownSignal.nil?
                        @shutdownSignal = received
                        exit(128 + received.value)
                    end
                end
            end
        end

        # Leaves durable installation records in place and cleans resources owned by this process.
        private def emergencyCleanup
            begin
                stopInterruptedInstallation
            ensure
                begin
                    restoreInterruptedTerminal
                ensure
                    cleanupTemporaryKernelConfigurations
                end
            end
        end

        # Stops the generated task and closes the parent log with its interrupted status.
        private def stopInterruptedInstallation
            process = @installationProcess
            signal = @shutdownSignal

            if process && !process.terminated?
                process.signal(signal || Signal::TERM)
            end
        rescue exception : RuntimeError
            # The task may have exited between the status check and signal delivery.
            if process && !process.terminated?
                STDERR.puts(exception.message)
            end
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
        end

        # Returns the prompt to its own line and restores the title after a caught signal.
        private def restoreInterruptedTerminal
            clearInterruptedProgress

            if @shutdownSignal && STDOUT.tty?
                STDOUT.puts
                resetTerminalTitle
                STDOUT.flush
            end
        end

        # Removes only unpublished kernel configuration workspaces created by this process.
        private def cleanupTemporaryKernelConfigurations
            @temporaryKernelConfigs.each do |path|
                FileUtils.rm_rf(File.dirname(path))
            end
        end

        def exitProgram(code = 0)
            resetTerminalTitle
            exit code
        end


        def getUserAgreement : Bool

            loop do
                userInput = gets.to_s

                if userInput.downcase == Default::YesReplyOption.downcase || userInput.downcase == Default::YesShortReplyOption.downcase
                    return true
                elsif userInput.downcase == Default::NoReplyOption.downcase || userInput.downcase == Default::NoShortReplyOption.downcase
                    return false
                else
                    return false
                end

            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getUserAgreement",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def updateInstallationTerminalTitle(index : Int32, limit : Int32, port : String, name : String, version : String, passNumber = 0)
            setTerminalTitle("#{Default::Name.capitalize} [#{(index+1)} / #{limit}]: #{Default::InstallingText} @#{port}:#{name}#{passNumber == 0 ? "" : " (Pass#{passNumber})"} /#{version}/")

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "updateInstallationTerminalTitle",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def updateUninstallationTerminalTitle(index : Int32, limit : Int32, port : String, name : String, version : String)
            setTerminalTitle("#{Default::Name.capitalize} [#{(index+1)} / #{limit}]: #{Default::UninstallingText} @#{port}:#{name} /#{version}/")

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "updateUninstallationTerminalTitle",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Removes the old software staging directory and recreates it as the service account.
        def cleanBuildingDirectory(path : String)
            prefix = File.expand_path(File.join(@settings.rootPath, Path::BuiltSoftwaresDirectory)).rstrip('/')
            workspace = File.expand_path(path).rstrip('/')

            if !workspace.starts_with?(prefix + "/")
                raise IO::Error.new(Default::InvalidBuildWorkspaceText % {path.inspect})
            end

            parts = workspace.lchop(prefix + "/").split('/')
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "cleanBuildingDirectory",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        # The currently installing and interrupted software are excluded from bootstrap replay.
        def completedInstalledSoftwares : Array(Software::Information)
            return @installedSoftwares.reject do |software|
                @pendingSoftwareInstallations.includes?(software.fullVersionName)
            end.uniq { |software| software.fullVersionName }
        end

        def recordInstallationDetails(directoryNumber : UInt128, symlinkNumber : UInt128, fileNumber : UInt128, totalSize : UInt128)
            @totalInstalledDirectoryNumber += directoryNumber
            @totalInstalledSymlinkNumber += symlinkNumber
            @totalInstalledFileNumber += fileNumber
            @totalInstalledSize += totalSize

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "recordInstallationDetails",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def getRequiredLibraries : String
            requireFileContent = File.read_lines("/#{Path::LibraryDirectory}#{Filename::RequiredLibraries}")
            requiredLibraries = String.new

            requireFileContent.each do |line|
                if line.includes?("require \".")
                    newLine = line.gsub("require \".","{{ read_file(\"/#{Path::LibraryDirectory}")+"\n"
                    newLine = newLine.insert(-3,".cr")+").id }}"+"\n"
                    requiredLibraries += newLine
                else
                    requiredLibraries += line+"\n"
                end
            end

            return requiredLibraries

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequiredLibraries",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def getRequestedSoftwareFullVersionNames
            result = "requestedSoftwareFullVersionNames = ["

            @requestedSoftwares.each_with_index do |software, index|

                if @requestedSoftwares.size == 1
                    result = "requestedSoftwareFullVersionNames = [\"#{software.fullVersionName}\"]"
                else
                    if index == 0
                        result += "\t\"#{software.fullVersionName}\",\n"
                    elsif index != @requestedSoftwares.size-1
                        result += "\t\t\t\t\t\t\t\t\t\"#{software.fullVersionName}\",\n"
                    else
                        result += "\t\t\t\t\t\t\t\t\t\"#{software.fullVersionName}\"]\n"
                    end
                end

            end

            return result

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequestedSoftwareFullVersionNames",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def getRequiredTargets(neededSoftwares : Array(Software::Information)) : String
            requiredTargetArrayResult = "targets = ["
            requiredTargetOptionsResult = "\n"
            requiredTargetClassResult = String.new

            additionalInformationNumber = 0
            indexResult = "targetsAdditionalInformationIndex = ["

            neededSoftwares.each_with_index do |software, index|
                #GENERATE TARGET ARRAY
                if neededSoftwares.size == 1
                    requiredTargetArrayResult += "Target#{index}.new(\"#{software.filePath}\")]"
                else
                    if index == 0
                        requiredTargetArrayResult += "\tTarget#{index}.new(\"#{software.filePath}\"),\n"
                    elsif index != neededSoftwares.size-1
                        requiredTargetArrayResult += "\t\t\tTarget#{index}.new(\"#{software.filePath}\"),\n"
                    else
                        requiredTargetArrayResult += "\t\t\tTarget#{index}.new(\"#{software.filePath}\")]\n"
                    end
                end

                #GENERATE TARGET OPTION ARRAY
                software.options.each do |option|
                    if option.active
                        requiredTargetOptionsResult += "targets[#{index}].information.enableOption(\"#{option.name}\")\n"
                    else
                        requiredTargetOptionsResult += "targets[#{index}].information.disableOption(\"#{option.name}\")\n"
                    end
                end

                #ITERATE ALL CLASS FILES
                fileContent = File.read_lines(software.requireFilePath)

                fileContent.each_with_index do |line, lineIndex|

                    #GENERATE TARGET CLASS BY INDEX
                    if lineIndex == 0
                        #Mark point for the task error parsor
                        requiredTargetClassResult += "\n#TARGET#{index}##{software.filePath}"
                        requiredTargetClassResult += "\n#{line.gsub("Target","Target#{index}")}"
                    else
                        requiredTargetClassResult += "\n#{line}"
                    end

                    #GENERATE ADDITIONAL INFORMATION INDEX ARRAY
                    if line.includes?("def showInformations")

                        if additionalInformationNumber >= 1
                            indexResult += ",\n"
                        end

                        if additionalInformationNumber == 0
                            indexResult += "\t#{index}"
                        elsif index != neededSoftwares.size-1
                            indexResult += "\t\t\t#{index}"
                        else
                            indexResult += "\t\t\t#{index}"
                        end

                        additionalInformationNumber += 1
                    end

                end

                requiredTargetClassResult += "\n"
            end

            indexResult += "]\n"

            if additionalInformationNumber == 0
                indexResult = "targetsAdditionalInformationIndex = Array(Int32).new\n"
            end

            return  requiredTargetClassResult +
                    "#END TARGET SECTION\n" +
                    requiredTargetArrayResult +
                    requiredTargetOptionsResult +
                    indexResult

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequiredTargets",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def startInstallationProcess(neededSoftwares : Array(Software::Information))
            outputToken = Random::Secure.hex(16)
            tasks = <<-CODE
                    puts

                    #LOADING LIBRARIES
                    #{getRequiredLibraries}

                    # Start ordinary task work with the service account's credentials.
                    ISM::Core::Security.dropToIsm

                    Colorize.enabled = true
                    STDOUT.sync = true
                    ISM::Core::InstallationOutput.taskToken = "#{outputToken}"

                    #LOADING REQUESTED SOFTWARE VERSION NAMES
                    #{getRequestedSoftwareFullVersionNames}

                    #LOADING TARGETS, ADDITIONAL INFORMATION INDEX AND NEEDED OPTIONS
                    #{getRequiredTargets(neededSoftwares)}

                    #LOADING DATABASE
                    Ism = ISM::CommandLine.new
                    at_exit { ISM::Core::Security.restoreSystemAccess(commandLine: Ism) }
                    Ism.installEmergencyCleanup
                    Ism.loadSettingsFiles
                    Ism.loadBaseDirectories
                    Ism.loadPortsDatabase
                    Ism.loadSoftwareDatabase
                    Ism.loadInstalledSoftwareDatabase
                    Ism.loadPendingSoftwareInstallations
                    Ism.requestedSoftwares = requestedSoftwareFullVersionNames.map { |entry| Ism.getSoftwareInformation(entry)}
                    Ism.softwarePlannedForInstallation = targets.map do |targetSoftware|
                        targetSoftware.information
                    end

                    limit = targets.size
                    installationStarted = Time.local
                    installationClock = Time.instant
                    installationResults = Array(ISM::Core::Notification::InstallationResult).new

                    targets.each_with_index do |target, index|
                        Ism.loadSystemInformationFile

                        information = target.information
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

                        begin
                            target.download
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "download",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"download".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            target.check
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "check",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"check".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            target.extract
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "extract",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"extract".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            target.patch
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "patch",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"patch".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

                        begin
                            target.prepare
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "prepare",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"prepare".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
                        end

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

                        begin
                            target.prepareInstallation
                        rescue exception
                            ISM::Error.show(className: "ISM::Software<|#\{information.colouredFullVersionName}|>",
                                            functionName: "prepareInstallation",
                                            errorTitle: ISM::CommandLine::Default::InstallationTaskFailureTitle,
                                            error: (ISM::CommandLine::Default::InstallationStepFailureMessage % {"prepareInstallation".colorize(ISM::Core::Colour::Default::Magenta), colouredFullVersionName}),
                                            exception: exception)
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

                        #Update the ISM instance to make sure the database is up to date and avoiding to reload everything
                        Ism.installedSoftwares.push(target.information)

                        Ism.cleanBuildingDirectory(builtSoftwareDirectoryPath)
                        Ism.finishSoftwareInstallation(software: information)

                        ISM::Core::Notification.softwareInstallationCompleted(index, limit, port, name, version, passNumber)

                        installationResults << ISM::Core::Notification::InstallationResult.new(name: name, version: version, buildTime: buildTime)

                    end

                    Ism.rebuildKernelForInstalledRequirements

                    targetsAdditionalInformationIndex.each do |index|
                        targets[index].showInformations
                    end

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
                        logPath: File.join(Ism.settings.rootPath, ISM::Path::LogsDirectory)
                    )

                    CODE

            generateTasksFile(tasks)

            buildTasksFile

            runTasksFile(softwareList: neededSoftwares, outputToken: outputToken)

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "startInstallationProcess",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def buildTasksFile
            if File.exists?("#{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}")
                Core::Security.runAsSuperUser {
                    Process.run(command: "/usr/bin/chattr -f -i #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                                shell: true)

                    Process.run(command: "/usr/bin/rm #{@settings.rootPath}#{Path::RuntimeDataDirectory}#{Filename::Task}",
                                shell: true)
                }
            end

            taskDirectory = File.join(@settings.rootPath, Path::RuntimeDataDirectory)
            sourcePath = File.join(taskDirectory, "#{Filename::Task}.cr")
            binaryPath = File.join(taskDirectory, Filename::Task)
            puts
            status, diagnostics = compileTask(taskDirectory: taskDirectory, sourcePath: sourcePath, binaryPath: binaryPath)
            puts

            # Crystal also writes warnings to stderr. The exit status decides if the build failed.
            if !status.success?
                ISM::Core::Notification.taskBuildError(error: diagnostics, path: sourcePath)
                exitProgram(code: 1)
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

        # Compiles the task while refreshing the terminal line until Crystal exits.
        # Example: the first frame appears immediately, even for a short build.
        private def compileTask(taskDirectory : String, sourcePath : String, binaryPath : String) : Tuple(Process::Status, String)
            success = false

            begin
                Core::Notification.taskCompilationProgress(frame: 0)
                compilerOutput = IO::Memory.new
                compiler = Process.new(command: "crystal",
                                       args: ["build", sourcePath, "-o", binaryPath],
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
                Core::Notification.taskCompilationResult(success: success)
            end
        end

        private def runTasksFile(softwareList : Array(Software::Information), outputToken : String)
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
                File.join(directory, "#{software.versionName}.log")
            end

            process = streamInstallationTask(logPaths: logPaths, outputToken: outputToken)

            if !process.success?
                exitProgram(code: 1)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "runTasksFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Streams a generated task with stdout and stderr in a single ordered pipe.
        # Example: a compiler diagnostic reaches the same log as the compiler's regular output.
        private def streamInstallationTask(logPaths : Array(String), outputToken : String) : Process::Status
            display = Core::InstallationOutput.new(token: outputToken, logPaths: logPaths)
            success = false
            process = Process.new(command: "exec ./#{Filename::Task} 2>&1",
                                  shell: true,
                                  input: Process::Redirect::Pipe,
                                  output: Process::Redirect::Pipe,
                                  chdir: File.join(@settings.rootPath, Path::RuntimeDataDirectory))

            @installationDisplay = display
            @installationProcess = process

            begin
                display.readTask(input: process.output, replies: process.input)
                status = process.wait
                success = status.success?
                return status
            ensure
                if !process.terminated?
                    process.terminate
                    process.wait
                end

                begin
                    display.finish(success: success)
                ensure
                    @installationDisplay = nil
                    @installationProcess = nil
                end
            end
        end

        # Synchronizes distinct ports concurrently and returns successes in registration order.
        # Example: with five ports, the fifth starts after one of four workers finishes.
        def synchronizePorts : Array(String)
            ports = @ports.uniq { |port| port.name }
            results = Channel(Tuple(Int32, Bool)).new
            successful = Array(Bool).new(ports.size, false)
            if ports.any? { |port| port.localDirectory }
                cleanCalculationAnimation

                ports.each_with_index do |port, index|
                    if port.localDirectory
                        successful[index] = port.synchronize
                    end
                end
            end

            nextPort = 0
            running = 0

            until nextPort == ports.size && running == 0
                while nextPort < ports.size && running < Default::SynchronizationWorkerLimit
                    port = ports[nextPort]

                    if !port.localDirectory
                        startPortSynchronization(port: port, index: nextPort, results: results)
                        running += 1
                    end

                    nextPort += 1
                end

                if running == 0
                    break
                end

                playCalculationAnimation(Default::SynchronizationWaitingText)

                select
                when result = results.receive
                    index, synchronized = result
                    successful[index] = synchronized
                    running -= 1
                when timeout(50.milliseconds)
                end
            end

            synchronizedPorts = Array(String).new
            index = 0

            while index < ports.size
                if successful[index]
                    synchronizedPorts << ports[index].name
                end

                index += 1
            end

            return synchronizedPorts

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "synchronizePorts",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            ensure
                cleanCalculationAnimation
        end

        # Starts one port sync and reports its outcome to the animation loop.
        # Example: a failed fetch still sends false so the next port can start.
        private def startPortSynchronization(port : ISM::Port, index : Int32, results : Channel(Tuple(Int32, Bool)))
            spawn do
                synchronized = false

                begin
                    synchronized = port.synchronize
                ensure
                    results.send({index, synchronized})
                end
            end
        end

        def getRequiredDependencies(softwares : Array(Software::Information), allowRebuild = false, allowDeepSearch = false, allowSkipUnavailable = false, skipSystemComponents = false, checkPackageChoices = true) : Hash(String, Software::Information)

            progress = @softwareCalculation
            dependencyHash = Hash(String, Software::Information).new
            currentDependencies = softwares.map { |entry| entry.toSoftwareDependency}
            nextDependencies = Array(Software::Dependency).new
            invalidDependencies = Array(Software::Information).new
            optionRequests = Hash(String, Set(String)).new
            resolvedVersions = Hash(Tuple(String, String), String).new
            processedRequests = Set(Tuple(String, Array(String))).new
            rootsByKey = softwares.to_h { |software| {software.hiddenName, software} }
            rootKeys = rootsByKey.keys.to_set

            if !skipSystemComponents
                @components.each do |component|
                    if !component.isConfigured
                        cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        ISM::Core::Notification.unconfiguredSystemComponent(component)
                        exitProgram
                    end
                end
            end

            loop do

                playCalculationAnimation

                if currentDependencies.empty?
                    break
                end

                currentDependencies.each_with_index do |dependency, index|
                    if progress
                        pending = currentDependencies.size - index - 1 + nextDependencies.size
                        progress.request(port: dependency.port, software: dependency.name, pass: dependency.getEnabledPass, pending: pending, planned: dependencyHash.size)
                    else
                        playCalculationAnimation
                    end

                    versionKey = {dependency.fullName, dependency.versionDescriptor}
                    resolvedVersion = resolvedVersions[versionKey] ||= dependency.version
                    key = dependency.hiddenName(resolvedVersion)

                    # Identical requests need only one metadata lookup per plan.
                    if checkPackageChoices && !resolvedVersion.empty? && !processedRequests.add?({key, dependency.options.sort})
                        next
                    end

                    dependencyInformation = dependency.information(resolvedVersion)
                    if root = rootsByKey[key]?
                        root.options.each do |option|
                            if !option.active && dependencyInformation.optionExist(option.name)
                                dependencyInformation.disableOption(option.name)
                            end
                        end
                    end

                    if progress && dependencyInformation.isValid
                        progress.checked(key: key)
                    end

                    if checkPackageChoices && dependencyInformation.isValid
                        if conflict = recordPackageOptions(optionRequests, key, dependency, dependencyInformation)
                            return rejectPackageChoice(conflict, allowSkipUnavailable)
                        end
                    end

                    installed = softwareIsInstalled(dependencyInformation)

                    if !installed || installed && allowRebuild  && softwareIsRequestedSoftware(dependencyInformation) && !dependencyInformation.passEnabled || allowDeepSearch || rootKeys.includes?(key)

                        if !dependencyInformation.isValid

                            invalidDependencies.push(Software::Information.new(port: dependency.port, name: dependency.name, version: dependency.requiredVersion))

                        end

                        if dependencyHash.has_key?(key)

                            hashOptions = dependencyHash[key].toSoftwareDependency.options.uniq
                            dependencyOptions = dependency.options.uniq

                            differentOptions = !((hashOptions - dependencyOptions | dependencyOptions - hashOptions).empty?)

                            needToEnableNewOnes = (dependencyOptions.any? { |option| !hashOptions.includes?(option)})

                            if differentOptions && needToEnableNewOnes

                                dependency.options.each do |option|
                                    playCalculationAnimation

                                    dependencyHash[key].enableOption(option)
                                end

                                nextDependencies.concat(dependencyHash[key].dependencies(allowDeepSearch, includeInstalled: checkPackageChoices))
                            end

                        else
                            dependencyHash[key] = dependencyInformation

                            nextDependencies.concat(dependencyHash[key].dependencies(allowDeepSearch, includeInstalled: checkPackageChoices))
                        end

                    end

                end

                currentDependencies, nextDependencies = nextDependencies, currentDependencies
                nextDependencies.clear

            end

            if progress
                progress.checkConflicts(planned: dependencyHash.size)
            end

            if !invalidDependencies.empty?

                invalidDependencies.each do |invalidDependency|
                    playCalculationAnimation

                    dependencyHash.values.each do |neededSoftware|
                        playCalculationAnimation

                        neededSoftware.dependencies(allowDeepSearch: true).each do |dependency|
                            playCalculationAnimation

                            information = dependency.information

                            if information.fullVersionName == invalidDependency.fullVersionName
                                reportMissingDependency(missingDependency: invalidDependency, relatedSoftware: neededSoftware)
                            end

                        end

                    end

                end

                if allowSkipUnavailable

                    return Hash(String, Software::Information).new

                else

                    @unavailableDependencySignals.each do |softwares|
                        cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        ISM::Core::Notification.unavailableDependency(softwares[0],softwares[1])
                        exitProgram
                    end

                end

            end

            if checkPackageChoices
                if conflict = findInstalledOptionConflict(dependencyHash, optionRequests, resolvedVersions)
                    return rejectPackageChoice(conflict, allowSkipUnavailable)
                end

                if conflict = findProviderConflict(dependencyHash.values)
                    return rejectPackageChoice(conflict, allowSkipUnavailable)
                end
            end

            return dependencyHash

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequiredDependencies",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Accumulates option demands before ISM's option setters can hide a conflict.
        # Example: two parents requesting different init options on the same build fail.
        private def recordPackageOptions(requests : Hash(String, Set(String)), key : String,
                                         dependency : Software::Dependency, software : Software::Information) : String?
            if software.uniqueOptions.empty? || dependency.options.empty?
                return nil
            end

            options = requests[key] ||= Set(String).new
            options.concat(dependency.options)

            if conflict = PackageChoices.optionConflict(software.uniqueOptions, options)
                return (ISM::CommandLine::Default::ExclusiveOptionsConflictPrefix % {key, conflict.join(" and ")})
            end

            return nil
        end

        # Checks retained packages whose option requirements affect a planned build.
        # Example: rebuilding a shared library with Openrc cannot discard Systemd
        # when a retained installed package still requires it.
        private def findInstalledOptionConflict(plan : Hash(String, Software::Information),
                                                 requests : Hash(String, Set(String)),
                                                 versions : Hash(Tuple(String, String), String)) : String?
            names = plan.values.reject(&.uniqueOptions.empty?).map(&.fullName).to_set

            if names.empty?
                return nil
            end

            @installedSoftwares.each do |software|
                if plan.has_key?(software.hiddenName)
                    next
                end

                software.installedChoiceDependencies.each do |dependency|
                    if dependency.options.empty? || !names.includes?(dependency.fullName)
                        next
                    end

                    versionKey = {dependency.fullName, dependency.versionDescriptor}
                    version = versions[versionKey] ||= dependency.version
                    key = dependency.hiddenName(version)

                    if target = plan[key]?
                        options = requests[key] ||= Set(String).new
                        options.concat(target.toSoftwareDependency.options)

                        if conflict = recordPackageOptions(requests, key, dependency, target)
                            return (ISM::CommandLine::Default::InstalledSoftwareRequirementSuffix % {conflict, software.fullVersionName})
                        end
                    end
                end
            end

            return nil
        end

        # Checks the proposed inventory using provider groups declared by package metadata.
        # Example: a systemd install conflicts with an installed OpenRC in its group.
        private def findProviderConflict(plan : Array(Software::Information)) : String?
            planned = plan.map { |software| software.fullName.downcase }.to_set
            present = @installedSoftwares.map { |software| software.fullName.downcase }.to_set
            present.concat(planned)
            groups = Array(Tuple(String, Array(String))).new

            (@components + plan + @installedSoftwares).each do |software|
                owner = software.fullName.downcase

                software.uniqueDependencies.each do |group|
                    groups << {owner, group.map(&.downcase).uniq}
                end
            end

            return PackageChoices.providerConflict(groups.uniq, present, planned)
        end

        # Reports a rejected install plan or returns an empty result to an update probe.
        # Example: an update blocked by an installed provider is skipped by the update scan.
        private def rejectPackageChoice(conflict : String, allowSkipUnavailable : Bool) : Hash(String, Software::Information)
            if allowSkipUnavailable
                return Hash(String, Software::Information).new
            end

            cleanCalculationAnimation
            ISM::Core::Notification.calculationDone
            Core::Notification.packageChoiceConflict(conflict: conflict)
            exitProgram(code: 1)
        end

        def getDependencyTree(software : Software::Information, softwareList : Hash(String, Software::Information), calculatedDependencies = Hash(String, Array(Software::Information)).new) : Array(Software::Information)

            dependencies = Hash(String, Software::Information).new

            currentDependencies = [software.toSoftwareDependency]
            nextDependencies = Array(Software::Dependency).new

            loop do

                playCalculationAnimation

                if currentDependencies.empty?
                    break
                end

                currentDependencies.each do |dependency|
                    playCalculationAnimation

                    key = dependency.hiddenName

                    if !dependencies.has_key?(key)

                        if calculatedDependencies.has_key?(key)
                            calculatedDependencies[key].each do |software|
                                playCalculationAnimation

                                dependencies[software.hiddenName] = software
                            end
                        else
                            if softwareList.has_key?(key)
                                dependencies[key] = softwareList[key]
                            else
                                dependencies[key] = software
                            end
                        end

                        nextDependencies += dependencies[key].dependencies
                    end

                end

                currentDependencies = nextDependencies.dup
                nextDependencies.clear

            end

            return dependencies.values

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getDependencyTree",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def getDependencyTable(softwareList : Hash(String, Software::Information)) : Hash(String, Array(Software::Information))

            calculatedDependencies = Hash(String, Array(Software::Information)).new

            progress = @softwareCalculation

            softwareList.each_value.with_index do |software, index|
                if progress
                    progress.buildTree(software: software, remaining: softwareList.size - index - 1, planned: softwareList.size)
                else
                    playCalculationAnimation
                end

                calculatedDependencies[software.hiddenName] = getDependencyTree(software, softwareList, calculatedDependencies)

                software.dependencies.each do |dependency|
                    playCalculationAnimation

                    dependencyInformation = dependency.information

                    if !softwareIsInstalled(dependencyInformation)
                        calculatedDependencies[dependency.hiddenName] = getDependencyTree(dependencyInformation, softwareList, calculatedDependencies)
                    end
                end
                if progress
                    progress.treeBuilt
                end
            end

            if progress
                progress.orderPlan(planned: softwareList.size)
            end

            keys = calculatedDependencies.keys
            keyToDelete = Array(String).new

            keys.each do |key1|
                playCalculationAnimation

                keys.each do |key2|
                    playCalculationAnimation

                    if key1 != key2

                        if calculatedDependencies[key1].any?{|dependency| dependency.hiddenName == key2} && calculatedDependencies[key2].any?{|dependency| dependency.hiddenName == key1}

                            #Codependency case
                            if softwaresAreCodependent(calculatedDependencies[key1][0], calculatedDependencies[key2][0])
                                #For both entry:
                                #-------------------
                                #If it's related to an optional codependency:
                                #   Clone and delete codependencies from clone list with different name (ex: name-codependency) (disable options if it relative to the options)
                                if !key1.includes?("-#{Default::CodependencyExtensionText}") && !key2.includes?("-#{Default::CodependencyExtensionText}") && !calculatedDependencies.has_key?(key1+"-#{Default::CodependencyExtensionText}") && !calculatedDependencies.has_key?(key2+"-#{Default::CodependencyExtensionText}")

                                    #RELATED TO OPTION OR DIRECT DEPENDENCY ?
                                    key1HaveOptionalCodependency = calculatedDependencies[key1][0].option(calculatedDependencies[key2][0].name)
                                    key2HaveOptionalCodependency = calculatedDependencies[key2][0].option(calculatedDependencies[key1][0].name)

                                    #--------------------------------------------------------------------
                                    if key1HaveOptionalCodependency
                                        calculatedDependencies[key1+"-#{Default::CodependencyExtensionText}"] = calculatedDependencies[key1].clone

                                        calculatedDependencies[key1+"-#{Default::CodependencyExtensionText}"].each do |dependency|
                                            playCalculationAnimation

                                            if dependency.hiddenName == key2
                                                calculatedDependencies[key1].delete(dependency)
                                            end
                                        end

                                        calculatedDependencies[key1+"-#{Default::CodependencyExtensionText}"][0].options.each do |option|
                                            playCalculationAnimation

                                            option.dependencies.each do |dependency|
                                                if dependency.hiddenName == key2
                                                    calculatedDependencies[key1][0].disableOption(option.name)

                                                    if softwareIsInstalled(calculatedDependencies[key1][0])
                                                        keyToDelete.push(key1)
                                                    end
                                                end
                                            end
                                        end

                                    end
                                    #--------------------------------------------------------------------

                                    #--------------------------------------------------------------------
                                    if key2HaveOptionalCodependency

                                        calculatedDependencies[key2+"-#{Default::CodependencyExtensionText}"] = calculatedDependencies[key2].clone

                                        calculatedDependencies[key2+"-#{Default::CodependencyExtensionText}"].each do |dependency|
                                            playCalculationAnimation

                                            if dependency.hiddenName == key1
                                                calculatedDependencies[key2].delete(dependency)
                                            end
                                        end

                                        calculatedDependencies[key2+"-#{Default::CodependencyExtensionText}"][0].options.each do |option|
                                            playCalculationAnimation

                                            option.dependencies.each do |dependency|
                                                if dependency.hiddenName == key1
                                                    calculatedDependencies[key2][0].disableOption(option.name)

                                                    if softwareIsInstalled(calculatedDependencies[key2][0])
                                                        keyToDelete.push(key2)
                                                    end
                                                end
                                            end
                                        end

                                    end
                                    #--------------------------------------------------------------------

                                end

                            #Inextricable dependency case
                            else
                                cleanCalculationAnimation
                                ISM::Core::Notification.calculationDone
                                ISM::Core::Notification.inextricableDependencies([calculatedDependencies[key1],calculatedDependencies[key2]])
                                exitProgram
                            end

                        end
                    end
                end
            end

            keyToDelete.uniq!

            keyToDelete.each do |key|
                calculatedDependencies.delete(key)
            end

            return calculatedDependencies

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getDependencyTable",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def getSortedDependencies(dependencyTable : Hash(String, Array(Software::Information))) : Array(Software::Information)

            result = dependencyTable.to_a.sort_by { |k, v| v.size }

            return result.map { |entry| entry[1][0] }

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getSortedDependencies",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def generateTasksFile(tasks : String)
            if !Dir.exists?("#{@settings.rootPath}#{Path::RuntimeDataDirectory}")
                Dir.mkdir_p("#{@settings.rootPath}#{Path::RuntimeDataDirectory}")
            end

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

        def getNeededSoftwares : Array(Software::Information)
            puts
            @softwareCalculation = Core::SoftwareCalculationOutput.new(initialRequests: @requestedSoftwares.size, terminalOutput: @calculationTerminal)
            roots = @requestedSoftwares.dup
            softwareHash = getRequiredDependencies(roots, allowRebuild: true)
            installed = completedInstalledSoftwares.reject(&.passEnabled)
            installedByName = installed.group_by(&.fullName)
            reverseLinks = nil

            if softwareHash.values.any? { |software| !software.passEnabled && installedByName.has_key?(software.fullName) }
                reverseLinks = ISM::Core::LibraryDependencies.new(root: @settings.rootPath, installed: installed).reverseDependencies
                loop do
                    rebuilds, _ = libraryRebuildPlan(plan: softwareHash.values, installedByName: installedByName, reverseLinks: reverseLinks)
                    break if rebuilds.empty?

                    roots.concat(rebuilds)
                    softwareHash = getRequiredDependencies(roots, allowRebuild: true)
                end
            end

            order = getSortedDependencies(getDependencyTable(softwareHash))
            if reverseLinks
                _, edges = libraryRebuildPlan(plan: order, installedByName: installedByName, reverseLinks: reverseLinks)
                return orderLinkedRebuilds(plan: order, libraryEdges: edges)
            end
            return order

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getNeededSoftwares",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            ensure
                stopSoftwareCalculation
        end

        # Follows ELF links from owners being updated to their installed consumers.
        private def libraryRebuildPlan(plan : Array(ISM::Software::Information),
                                       installedByName : Hash(String, Array(ISM::Software::Information)),
                                       reverseLinks : Hash(String, Array(ISM::Software::Information))) : Tuple(Array(ISM::Software::Information), Set(Tuple(String, String)))
            pending = plan.reject(&.passEnabled)
            queued = pending.map(&.fullVersionName).to_set
            rebuilds = [] of ISM::Software::Information
            edges = Set(Tuple(String, String)).new
            index = 0

            while index < pending.size
                incoming = pending[index]
                index += 1
                if previous = installedByName[incoming.fullName]?
                    incomingVersion = SemanticVersion.parse(incoming.version)
                    previous.each do |provider|
                        next if SemanticVersion.parse(provider.version) > incomingVersion

                        if consumers = reverseLinks[provider.fullVersionName]?
                            consumers.each do |consumer|
                                next if consumer.fullVersionName == incoming.fullVersionName
                                next unless acceptsUpdatedLibrary?(consumer: consumer, previous: provider, incoming: incoming)

                                edges << {incoming.fullVersionName, consumer.fullVersionName}
                                if queued.add?(consumer.fullVersionName)
                                    rebuilds << consumer
                                    pending << consumer
                                end
                            end
                        end
                    end
                end
            end

            return {rebuilds, edges}
        end

        # Honour an existing version constraint without requiring a declaration to discover an ELF link.
        private def acceptsUpdatedLibrary?(consumer : ISM::Software::Information, previous : ISM::Software::Information,
                                           incoming : ISM::Software::Information) : Bool
            requirements = consumer.installedChoiceDependencies.select { |dependency| dependency.fullName == incoming.fullName }
            return true if requirements.empty?

            identity = incoming.fullName.downcase
            previousInventory = {identity => [previous]}
            incomingInventory = {identity => [incoming]}
            applicable = requirements.select do |dependency|
                !installedRemovalMatches(dependency: dependency, inventory: previousInventory).empty?
            end

            if applicable.empty?
                applicable = requirements
            end

            return applicable.all? do |dependency|
                !installedRemovalMatches(dependency: dependency, inventory: incomingInventory).empty?
            end
        end

        # Keeps declared dependencies in the ordering alongside links found in installed objects.
        private def orderLinkedRebuilds(plan : Array(ISM::Software::Information),
                                        libraryEdges : Set(Tuple(String, String))) : Array(ISM::Software::Information)
            return plan if libraryEdges.empty? || plan.map(&.fullVersionName).uniq.size != plan.size

            inventory = plan.group_by { |software| software.fullName.downcase }
            byIdentity = plan.to_h { |software| {software.fullVersionName, software} }
            after = Hash(String, Set(String)).new { |hash, key| hash[key] = Set(String).new }
            before = Hash(String, Set(String)).new { |hash, key| hash[key] = Set(String).new }

            plan.each do |consumer|
                consumer.installedChoiceDependencies.each do |dependency|
                    installedRemovalMatches(dependency: dependency, inventory: inventory).each do |provider|
                        libraryEdges << {provider.fullVersionName, consumer.fullVersionName}
                    end
                end
            end

            libraryEdges.each do |(provider, consumer)|
                if provider != consumer && byIdentity.has_key?(provider) && byIdentity.has_key?(consumer)
                    after[provider] << consumer
                    before[consumer] << provider
                end
            end

            ready = plan.select { |software| before[software.fullVersionName].empty? }.map(&.fullVersionName)
            emitted = Set(String).new
            ordered = [] of ISM::Software::Information
            index = 0
            while index < ready.size
                provider = ready[index]
                index += 1
                emitted << provider
                ordered << byIdentity[provider]
                after[provider].each do |consumer|
                    before[consumer].delete(provider)
                    ready << consumer if before[consumer].empty?
                end
            end

            # The existing solver handles recipe codependencies. Keep its order for any ELF cycle.
            return ordered + plan.reject { |software| emitted.includes?(software.fullVersionName) }
        end

        # Resolves removal arguments against installed records, including retired recipes.
        # Example: Tool selects Tool 1.0 when it is the only installed version.
        def getExplicitUninstallPlan(requests : Array(String)) : Array(Software::Information)
            selected = requests.map do |request|
                name = request.downcase
                matches = @installedSoftwares.select do |software|
                    [software.name, software.fullName, software.versionName, software.fullVersionName].any? do |identifier|
                        identifier.downcase == name
                    end
                end

                if matches.empty?
                    raise ArgumentError.new(Default::InstalledRemovalNoMatch % {request})
                end

                if matches.size > 1
                    names = matches.map { |software| software.fullVersionName }.sort.join(", ")
                    raise ArgumentError.new(Default::InstalledRemovalAmbiguous % {request, names})
                end

                matches.first
            end

            selected = selected.uniq { |software| software.fullVersionName }
            validateExplicitRemoval(selected: selected)
            return selected
        end

        # Blocks removals that would break a currently satisfied installed dependency.
        private def validateExplicitRemoval(selected : Array(Software::Information))
            removed = selected.map { |software| software.fullVersionName }.to_set
            components = configuredRemovalComponents
            inventory = installedRemovalInventory(components: components)
            componentNames = components.map { |root| root.fullVersionName }.to_set

            selected.each do |software|
                if componentNames.includes?(software.fullVersionName)
                    raise ArgumentError.new(Default::InstalledRemovalConfiguredComponent % {software.fullVersionName})
                end
            end

            (@installedSoftwares + components).each do |software|
                if removed.includes?(software.fullVersionName)
                    next
                end

                software.installedChoiceDependencies.each do |dependency|
                    matches = installedRemovalMatches(dependency: dependency, inventory: inventory)

                    if !matches.empty? && matches.all? { |entry| removed.includes?(entry.fullVersionName) }
                        raise ArgumentError.new(Default::InstalledRemovalRequired % {software.fullVersionName, "#{dependency.fullName}#{dependency.versionDescriptor}"})
                    end
                end
            end
        end

        # Keeps the installed graph reachable from favourites and configured components.
        # Example: an installed 1.0 library remains protected even when the ports offer 2.0.
        def getUnneededSoftwares : Array(Software::Information)
            byVersion = @installedSoftwares.to_h { |software| {software.fullVersionName, software} }
            pending = configuredRemovalComponents
            inventory = installedRemovalInventory(components: pending)

            @favouriteGroups.each do |group|
                group.softwares.each do |name|
                    software = byVersion[name]?

                    if !software
                        raise ArgumentError.new(Default::InstalledRemovalMissingFavourite % {name})
                    end

                    pending << software
                end
            end

            if pending.empty? && !@installedSoftwares.empty?
                raise ArgumentError.new(Default::InstalledRemovalNoRoots)
            end

            protectedVersions = Set(String).new

            until pending.empty?
                playCalculationAnimation
                software = pending.pop

                if !protectedVersions.add?(software.fullVersionName)
                    next
                end

                missingChoices = software.getMissingSelectedDependencies
                if !missingChoices.empty?
                    raise ArgumentError.new(Default::InstalledRemovalMissingChoice % {software.fullVersionName, missingChoices.first.join(" / ")})
                end

                software.installedChoiceDependencies.each do |dependency|
                    matches = installedRemovalMatches(dependency: dependency, inventory: inventory)

                    if matches.empty?
                        raise ArgumentError.new(Default::InstalledRemovalMissingDependency % {software.fullVersionName, "#{dependency.fullName}#{dependency.versionDescriptor}"})
                    end

                    pending.concat(matches)
                end
            end

            return @installedSoftwares.reject { |software| protectedVersions.includes?(software.fullVersionName) }
        end

        # Includes configured system components as roots even when they have no installed file record.
        private def configuredRemovalComponents : Array(Software::Information)
            return @components.select { |component| component.isConfigured }
        end

        # Uses installed records first when a configured component also has an installation record.
        private def installedRemovalInventory(components : Array(Software::Information)) : Hash(String, Array(Software::Information))
            inventory = (@installedSoftwares + components).uniq { |software| software.fullVersionName }
            return inventory.group_by { |software| software.fullName.downcase }
        end

        # Checks saved version constraints, options and bootstrap passes against installed records only.
        private def installedRemovalMatches(dependency : Software::Dependency, inventory : Hash(String, Array(Software::Information))) : Array(Software::Information)
            versions = inventory.fetch(dependency.fullName.downcase, [] of Software::Information)
            requirement = dependency.versionDescriptor

            if requirement.includes?('<') || requirement.includes?('>')
                available = AvailableSoftware.new(port: dependency.port, name: dependency.name, versions: versions)
                versions = available.getVersionsByCondition(condition: requirement)
            elsif !requirement.empty?
                versions = versions.select { |software| software.version == requirement }
            end

            return versions.select { |software| installedRemovalOptionsMatch?(software: software, dependency: dependency) }
        end

        # A completed build can satisfy a bootstrap pass, while an incomplete pass cannot replace a completed build.
        private def installedRemovalOptionsMatch?(software : Software::Information, dependency : Software::Dependency) : Bool
            if dependency.passEnabled
                if !software.passEnabled
                    return true
                end

                requiredPass = dependency.getEnabledPass.lchop("Pass").to_i
                return software.getEnabledPassNumber >= requiredPass
            end

            return !software.passEnabled && dependency.options.all? { |name| software.option(name) }
        end

        def getSoftwaresToUpdate : Array(Software::Information)
            softwareToUpdate = Array(Software::Information).new
            skippedUpdates = false

            #FOR EACH INSTALLED SOFTWARE, WE CHECK IF THERE IS ANY BETTER VERSION
            @installedSoftwares.each do |installedSoftware|

                playCalculationAnimation

                #We check all available softwares in the database
                @softwares.each do |availableSoftware|

                    playCalculationAnimation

                    currentVersion = SemanticVersion.parse(installedSoftware.version)
                    greatestSoftware = availableSoftware.greatestVersion
                    greatestVersion = SemanticVersion.parse(greatestSoftware.version)

                    if installedSoftware.fullName == availableSoftware.fullName
                        #TO DO: Add a condition for the case when there is an update for the kernel
                        if currentVersion < greatestVersion && !softwareIsInstalled(greatestSoftware)
                            #We test first if the software is installable
                            installable = !(getRequiredDependencies([greatestSoftware],allowSkipUnavailable: true)).empty?

                            if !installable
                                skippedUpdates = true
                            else
                                #Missing options check from the previous version
                                softwareToUpdate.push(greatestSoftware)
                            end

                        end
                    end

                end

            end

            cleanCalculationAnimation
            ISM::Core::Notification.calculationDone

            if skippedUpdates
                ISM::Core::Notification.skippedUpdates

                #Remove duplicate skipped updates
                @unavailableDependencySignals.uniq! { |entry| [entry[0].fullVersionName,entry[1].fullVersionName]}

                #Show all skipped updates
                @unavailableDependencySignals.each do |signal|
                    ISM::Core::Notification.unavailableDependency(signal[0], signal[1], allowTitle: false)
                end

            end

            puts

            return softwareToUpdate

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getSoftwaresToUpdate",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def addPatch(path : String, softwareVersionName : String) : Bool
            if !Dir.exists?(@settings.rootPath+Path::PatchesDirectory+"/#{softwareVersionName}")
                Dir.mkdir_p(@settings.rootPath+Path::PatchesDirectory+"/#{softwareVersionName}")
            end

            patchFileName = path.lchop(path[0..path.rindex("/")])

            begin
                FileUtils.cp(   path,
                                @settings.rootPath+Path::PatchesDirectory+"/#{softwareVersionName}/#{patchFileName}")
            rescue
                return false
            end

            return true

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "addPatch",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def deletePatch(patchName : String, softwareVersionName : String) : Bool
            path = @settings.rootPath+Path::PatchesDirectory+"/#{softwareVersionName}/#{patchName}"

            begin
                FileUtils.rm(path)
            rescue
                return false
            end

            return true

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "deletePatch",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Relative to chroot
        private def taskRelativeDirectoryPath : String
            root = ((targetSystemInformation.handleChroot || !targetSystemInformation.handleChroot && @settings.rootPath != "/") ? "/" : @settings.rootPath)

            return "#{root}#{Path::TemporaryDirectory}"
        end

        #Relative to chroot
        private def taskRelativeFilePath : String
            return "#{taskRelativeDirectoryPath}#{Filename::Task}"
        end

        private def taskAbsoluteDirectoryPath : String
            return "#{@settings.rootPath}#{Path::TemporaryDirectory}"
        end

        private def taskAbsoluteFilePath : String
            return "#{taskAbsoluteDirectoryPath}#{Filename::Task}"
        end

        private def hostSystemInformationFilePath : String
            return "/#{CommandLine::SystemInformation::Default::SystemInformationFilePath}"
        end

        def hostSystemInformation : CommandLine::SystemInformation
            return CommandLine::SystemInformation.loadConfiguration(hostSystemInformationFilePath)
        end

        def targetSystemInformationFilePath : String
            return "#{@settings.rootPath}#{CommandLine::SystemInformation::Default::SystemInformationFilePath}"
        end

        def targetSystemInformation : CommandLine::SystemInformation
            return CommandLine::SystemInformation.loadConfiguration(targetSystemInformationFilePath)
        end

        private def runTasks(   tasks : String,
                        asRoot = false,
                        viaChroot = false,
                        quiet = false,
                        input = Process::Redirect::Inherit,
                        output = Process::Redirect::Inherit,
                        error = Process::Redirect::Inherit) : Process::Status

            # We first check if there is any task left
            if File.exists?("#{taskAbsoluteFilePath}")
                process = Core::Security.runAsSuperUser {
                    Process.run(command: "rm #{taskAbsoluteFilePath}",
                                shell: true)
                }
            end

            if !Dir.exists?(taskAbsoluteDirectoryPath)
                Dir.mkdir_p(taskAbsoluteDirectoryPath)
            end

            File.write(taskAbsoluteFilePath, tasks)

            process = Core::Security.runAsSuperUser {
                Process.run(command:    "chmod +x #{taskAbsoluteFilePath}",
                            input: (quiet ? Process::Redirect::Close : input),
                            output: (quiet ? Process::Redirect::Close : output),
                            error: (quiet ? Process::Redirect::Close : error),
                            shell:      true)
            }

            if viaChroot
                user = (asRoot ? "0" : Core::Security::Default::Id.to_s)
                userspec = "--userspec=#{user}:#{user}"

                command = "HOME=/var/lib/#{Default::Name} chroot #{userspec} #{@settings.rootPath} #{taskRelativeFilePath}"
            else
                command = "#{taskAbsoluteFilePath}"
            end

            process = Core::Security.runAsSuperUser(validCondition: (viaChroot || asRoot)) {
                Process.run(command:    command,
                            input: (quiet ? Process::Redirect::Close : input),
                            output: (quiet ? Process::Redirect::Close : output),
                            error: (quiet ? Process::Redirect::Close : error),
                            shell:      true)
            }

            return process

            rescue exception
                raisedError =  <<-ERROR
                System command failure
                command: #{command}
                viaChroot: #{viaChroot}
                ERROR

                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "runTasks",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the following process:\n#{raisedError}",
                                exception: exception)
        end

        def runSystemCommand(   command : String | Array(String),
                                path = "/", environment = Hash(String, String).new,
                                environmentFilePath = String.new,
                                quiet = false,
                                asRoot = false,
                                viaChroot = true,
                                input = Process::Redirect::Inherit,
                                output = Process::Redirect::Inherit,
                                error = Process::Redirect::Inherit,
                                installerOutput : Bool = false) : Process::Status

            rootMode = false

            environmentCommand = String.new
            profile = String.new
            requestedCommands = String.new

            if environmentFilePath != ""
                environmentCommand = "source \"#{environmentFilePath}\" && "
            end

            environment.keys.each do |key|
                environmentCommand += "#{key}=\"#{environment[key]}\" "
            end

            if targetSystemInformation.handleChroot || !targetSystemInformation.handleChroot && @settings.rootPath == "/"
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
                requestedCommands = "cd #{path} && HOME=/var/lib/#{Default::Name} #{environmentCommand} #{command}"
            else
                requestedCommands = command.map { |entry| "cd #{path} && HOME=/var/lib/#{Default::Name} #{environmentCommand} #{entry}"}.join("\n")
            end

            tasks = <<-TASKS
            #!/bin/bash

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
                                viaChroot: targetSystemInformation.handleChroot && viaChroot && @settings.rootPath != "/",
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
                                    #{tasks}
                                    asRoot: #{rootMode}
                                    viaChroot: #{targetSystemInformation.handleChroot && viaChroot}
                                    TEXT
            )
            #-------------------------------------------------------------TRACELOG

            return process

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "runSystemCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def runFile(file : String, arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, installerOutput : Bool = false)
            requestedCommands = "./#{file} #{arguments}"

            process = runSystemCommand(command: requestedCommands, path: path, environment: environment,
                                       environmentFilePath: environmentFilePath, installerOutput: installerOutput)

            if !process.success?
                ISM::Core::Notification.runSystemCommandError(requestedCommands, path, environment, environmentFilePath)
                exitProgram
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "runFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def cleanKernelSources
            requestedCommands = "#{kernelMakeCommand} clean"
            path = quoteKernelCommandPath(path: kernelPathForCommand(path: kernelSourcesPath))

            process = runSystemCommand( command: requestedCommands,
                                        asRoot: true,
                                        path: path)

            if !process.success?
                ISM::Core::Notification.runSystemCommandError(requestedCommands, path)
                exitProgram(code: 1)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "cleanKernelSources",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Rebuilds after an install batch when its requirements are absent from the installed kernel.
        # Example: a package requiring CONFIG_USB triggers one build when USB is disabled.
        def rebuildKernelForInstalledRequirements
            if !@settings.autoBuildKernel || !kernelIsSelected
                return
            end

            installedConfigPath = installedKernelConfigPath

            if !File.file?(installedConfigPath)
                return
            end

            loadNeededKernelOptions
            targets, exact = kernelRequirements
            installedConfiguration = KernelDependencySolver.readKernelConfiguration(configPath: installedConfigPath)
            unmet = KernelConfiguration.unmetRequirements(config: installedConfiguration, targets: targets, exact: exact)

            if unmet.empty?
                return
            end

            if !File.file?(File.join(kernelSourcesPath, "Kconfig"))
                raise IO::Error.new((ISM::CommandLine::Default::KernelSourcesAreMissingUnmetRequirementsText % {unmet.join("; ")}))
            end

            architecture = kernelConfigurationArchitecture
            catalog = KernelOptionCatalog.new(root: kernelSourcesPath, architecture: architecture)
            if installedKernelRequirementsMet?(catalog: catalog, targets: targets, exact: exact, architecture: architecture,
                                               configuration: installedConfiguration)
                return
            end

            configPath = createTemporaryKernelConfig(baselinePath: installedConfigPath)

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
                exitProgram(code: 1)
            rescue exception
                Core::Notification.kernelResolutionStatus(solved: false)
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "rebuildKernelForInstalledRequirements",
                                errorTitle: ISM::CommandLine::Default::KernelRebuildFailedText,
                                error: ISM::CommandLine::Default::InstalledKernelRequirementsFailure,
                                exception: exception, kernelSymbols: true)
        end

        # Locates the saved configuration of the kernel that ISM last installed.
        # Example: version 6.18 uses boot/config-linux-6.18 inside the target root.
        private def installedKernelConfigPath : String
            return File.join(@settings.rootPath, "boot", "config-linux-#{mainKernelVersion}")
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
                exitProgram(code: 1)
            rescue exception
                Core::Notification.kernelResolutionStatus(solved: false)
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "generateKernelConfiguration",
                                errorTitle: "Execution failure",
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

            value = Core::Notification.kernelOptionEnableMode
            if !value
                raise ArgumentError.new(Default::KernelOptionChangeCancelledText)
            end

            return value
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
        end

        # Loads the selected architecture's Kconfig declarations without reading or writing .config.
        def selectedKernelOptionCatalog : KernelOptionCatalog
            path = File.join(kernelSourcesPath, "Kconfig")
            if !File.file?(path)
                raise IO::Error.new(Default::KernelConfigurationSourcesMissingText % {path})
            end

            return KernelOptionCatalog.new(root: kernelSourcesPath, architecture: kernelConfigurationArchitecture)
        end

        # Reads the values of the selected source or installed configuration without creating one.
        def savedKernelOptionValues : Hash(String, String)?
            path = kernelOptionChangeBaselinePath
            if !File.file?(path) || File.size(path) == 0
                return nil
            end

            return KernelConfiguration.configValues(config: KernelDependencySolver.readKernelConfiguration(configPath: path))
        end

        # Uses the source configuration first, then the configuration of the installed kernel.
        # When neither exists the temporary configuration is seeded by defconfig.
        private def kernelOptionChangeBaselinePath : String
            path = kernelConfigPath
            if File.file?(path) && File.size(path) > 0
                return path
            end

            return installedKernelConfigPath
        end

        # Checks the normalized candidate, including changes Kconfig made to dependent symbols.
        private def checkKernelOptionChange(catalog : KernelOptionCatalog, configuration : String, name : String, value : String)
            softwares = kernelRequirementPackages
            targets, exact = KernelConfiguration.requirements(packages: softwares, recorded: @neededKernelOptions)
            replacements = loadKernelReplacements
            originalNames = targets.keys | exact.keys
            targets, exact = KernelConfiguration.resolveRequirements(catalog: catalog, targets: targets, exact: exact,
                architecture: kernelConfigurationArchitecture, packages: softwares, recorded: @neededKernelOptions, replacements: replacements)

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
        end

        # Reads the selected build mode from the target's ISM settings.
        # Example: buildKernelOptionsAsModule=false prefers a built-in USB driver.
        private def kernelBuildPreference : ISM::KernelDependencySolver::Default::KconfigTristate
            if @settings.buildKernelOptionsAsModule
                return ISM::KernelDependencySolver::Default::KconfigTristate::Module
            end

            return ISM::KernelDependencySolver::Default::KconfigTristate::Yes
        end

        # Creates a private Kconfig copy and returns its path for the caller to use and remove.
        # Example: a failed olddefconfig leaves the active .config untouched.
        private def createTemporaryKernelConfig(baselinePath : String = kernelConfigPath) : String
            parent = kernelConfigTemporaryDirectory
            directory = File.join(parent, "kernel-config-#{Random::Secure.hex(12)}")
            Dir.mkdir(directory, 0o700)
            begin
                configPath = File.join(directory, File.basename(kernelConfigPath))
                configuration = ""

                if File.file?(baselinePath)
                    configuration = KernelDependencySolver.readKernelConfiguration(configPath: baselinePath)
                end

                @temporaryKernelConfigs.add(configPath)
                writeKernelConfiguration(configPath: configPath, configuration: configuration)
                return configPath
            rescue exception
                FileUtils.rm_rf(directory)
                raise exception
            end
        end

        # Removes the private working directory created for this temporary configuration.
        # Example: removing /tmp/ism/kernel-config-123/.config also removes kernel-config-123.
        private def removeTemporaryKernelConfig(configPath : String)
            FileUtils.rm_rf(File.dirname(configPath))
            @temporaryKernelConfigs.delete(configPath)
        end

        # Locates ISM's writable scratch directory for the target system.
        # Example: a chroot under /mnt/target uses /mnt/target/tmp/ism.
        private def kernelConfigTemporaryDirectory : String
            return File.join(@settings.rootPath, Path::TemporaryDirectory)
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
        end

        # Keeps the existing .config if writing or replacing the staging file fails.
        private def publishKernelConfiguration(configuration : String)
            stagingFile = File.tempfile(".#{Default::Name}-kconfig-", nil, dir: kernelSourcesPath)

            begin
                stagingFile << configuration
                stagingFile.chmod(0o644)
                stagingFile.close
                File.rename(stagingFile.path, kernelConfigPath)
            ensure
                stagingFile.close
                File.delete?(stagingFile.path)
            end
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
            resolvedTargets, resolvedExact = KernelConfiguration.resolveRequirements(catalog: catalog, targets: targets, exact: exact,
                architecture: architecture, packages: kernelRequirementPackages, recorded: @neededKernelOptions, replacements: loadKernelReplacements)
            return KernelConfiguration.unmetRequirements(config: configuration, targets: resolvedTargets, exact: resolvedExact).empty?
        rescue failure : KernelConfiguration::ResolutionFailure
            return false
        end

        # Resolves the original requirements before offering to edit a temporary configuration.
        private def resolveKernelConfigurationWithExploration(configPath : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                                              exact : Hash(String, String), preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                                              catalog : KernelOptionCatalog? = nil) : Tuple(String, Hash(String, String))
            baseline = readKernelBaseline(configPath: configPath)
            replacements = loadKernelReplacements

            begin
                configuration = resolveKernelConfiguration(configPath: configPath, targets: targets, exact: exact,
                    preference: preference, catalog: catalog, replacements: replacements)
                return {configuration, Hash(String, String).new}
            rescue failure : KernelConfiguration::ResolutionFailure
                if explainKernelResolutionFailure(failure: failure) && (failure.canRetry? || failure.unresolvedSymbol)
                    catalog ||= KernelOptionCatalog.new(root: kernelSourcesPath, architecture: kernelConfigurationArchitecture)
                    result = editKernelConfiguration(configPath: configPath, baseline: baseline, targets: targets, exact: exact,
                        preference: preference, catalog: catalog, replacements: replacements, failure: failure)
                    if result
                        return result
                    end
                end

                raise failure
            end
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
        end

        # Highlights the reason label and any symbols in the underlying diagnostic.
        private def showKernelResolutionReason(failure : KernelConfiguration::ResolutionFailure)
            reason = Default::KernelResolutionReasonText % {failure.message}
            Core::Notification.kernelResolutionMessage(message: Core::Notification.colourReasonLabels(text: reason))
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
        end

        # Sends questions to the parent terminal when running in a generated task.
        private def kernelResolutionAgreement(event : String, question : String) : Bool
            token = Core::InstallationOutput.taskToken
            if token
                Core::InstallationOutput.signal(token: token, event: event)
                return STDIN.gets(chomp: true) == Core::InstallationOutput::Default::KernelAcceptedReply
            end

            return Core::Notification.kernelResolutionAgreement(question: question)
        end

        # Keeps edits and replacements in memory until Kconfig verifies them and the user approves.
        private def editKernelConfiguration(configPath : String, baseline : String, targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                            exact : Hash(String, String), preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                            catalog : KernelOptionCatalog, replacements : Hash(String, String),
                                            failure : KernelConfiguration::ResolutionFailure) : Tuple(String, Hash(String, String))?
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
                        catalog: catalog, replacements: replacements.merge(pending), edits: edits)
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
        end

        # Uses the same numbered prompt for direct runs and generated installation tasks.
        private def readKernelReplacementNumber : String?
            token = Core::InstallationOutput.taskToken
            if token
                Core::InstallationOutput.signal(token: token, event: Core::InstallationOutput::Default::KernelReplacementNumberEvent)
                return STDIN.gets(chomp: true)
            end

            return Core::Notification.readKernelReplacementNumber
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
        end

        # Reads approved replacements for the current kernel version and architecture.
        private def loadKernelReplacements : Hash(String, String)
            path = kernelReplacementSettingsPath
            settings = readKernelReplacementSettings(path: path)
            if settings.empty?
                return Hash(String, String).new
            end
            return settings[kernelReplacementScope]? || Hash(String, String).new
        end

        # Publishes approved replacements as one atomic update, preserving other kernel versions.
        private def saveKernelReplacements(replacements : Hash(String, String))
            if replacements.empty?
                return
            end

            path = kernelReplacementSettingsPath
            Dir.mkdir_p(File.dirname(path))
            File.open("#{path}.lock", "a") do |lock|
                lock.flock_exclusive
                settings = readKernelReplacementSettings(path: path)
                scope = kernelReplacementScope
                settings[scope] = (settings[scope]? || Hash(String, String).new).merge(replacements)
                temporary = File.tempfile(".kernel-symbols-", ".inf", dir: File.dirname(path))
                begin
                    Core::Data.writeField(temporary, Default::KernelReplacementSection, settings)
                    temporary.close
                    File.rename(temporary.path, path)
                ensure
                    temporary.close
                    File.delete?(temporary.path)
                end
            end

            replacements.each do |obsolete, replacement|
                Core::Notification.kernelResolutionMessage(message: Default::KernelReplacementRecordedText % {replacement, obsolete})
            end
        rescue exception
            raise IO::Error.new(Default::KernelReplacementSettingsFailureText % {path, exception.message})
        end

        # Returns the target system's replacement database, independent of the active .config.
        private def kernelReplacementSettingsPath : String
            return File.join(@settings.rootPath, Path::SettingsDirectory, Default::KernelReplacementSettingsFilename)
        end

        # Distinguishes kernels with different versions or Kconfig architectures.
        private def kernelReplacementScope : String
            return "#{selectedKernel.fullVersionName}:#{kernelConfigurationArchitecture}"
        end

        # Reports corrupt replacement records instead of silently ignoring prior approvals.
        private def readKernelReplacementSettings(path : String) : Hash(String, Hash(String, String))
            if !File.exists?(path)
                return Hash(String, Hash(String, String)).new
            end
            document = Core::Data.parse(content: File.read(path), source: path)
            section = document.section(name: Default::KernelReplacementSection)
            return section ? document.decode(section, Hash(String, Hash(String, String))) : Hash(String, Hash(String, String)).new
        rescue exception
            raise IO::Error.new(Default::KernelReplacementSettingsFailureText % {path, exception.message})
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
        end

        # Seeds an empty temporary configuration with the kernel's defaults.
        private def readKernelBaseline(configPath : String) : String
            if File.size(configPath) == 0
                runKernelConfigTarget(configPath: configPath, target: Settings::Default::KernelConfigTargets[:initial])
            end

            return KernelDependencySolver.readKernelConfiguration(configPath: configPath)
        end

        # Tries the requested values, then computes missing direct dependencies if needed.
        # Example: if a direct USB_CAMERA request is removed, solve for the USB prerequisites.
        private def resolveKernelConfiguration(configPath : String,
                                               targets : Hash(String, ISM::KernelDependencySolver::Default::KconfigTristate?),
                                               exact : Hash(String, String),
                                               preference : ISM::KernelDependencySolver::Default::KconfigTristate,
                                               catalog : KernelOptionCatalog? = nil, replacements = Hash(String, String).new,
                                               edits = Hash(String, String).new) : String
            calculation = Core::KernelCalculationOutput.new
            return calculateKernelConfiguration(configPath: configPath, targets: targets, exact: exact,
                                                preference: preference, catalog: catalog, replacements: replacements,
                                                edits: edits, calculation: calculation)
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
                                                 edits : Hash(String, String), calculation : Core::KernelCalculationOutput) : String
            baseline = KernelDependencySolver.readKernelConfiguration(configPath: configPath)

            if targets.empty? && exact.empty? && edits.empty?
                return checkKernelCandidate(configPath: configPath, configuration: baseline, calculation: calculation)
            end

            architecture = kernelConfigurationArchitecture
            catalog ||= KernelOptionCatalog.new(root: kernelSourcesPath, architecture: architecture)
            targets, exact = KernelConfiguration.resolveRequirements(catalog: catalog, targets: targets, exact: exact,
                architecture: architecture, packages: kernelRequirementPackages, recorded: @neededKernelOptions, replacements: replacements)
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
                calculation.update(symbol: name, value: state.toConfig)
            end

            loop do
                scope = focus.size
                verify = ->(candidate : String) do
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
        end

        # Counts each candidate only after Linux has checked it successfully.
        # Example: pruning a symbol value in memory does not increase the count.
        private def checkKernelCandidate(configPath : String, configuration : String, calculation : Core::KernelCalculationOutput) : String
            calculation.update(symbol: "")
            result = normalizeKernelConfiguration(configPath: configPath, configuration: configuration)
            calculation.candidateChecked
            return result
        end

        # Asks the kernel's own tool to enforce dependencies, defaults and choices.
        # Example: olddefconfig updates the scratch .config and then ISM reads it back.
        private def normalizeKernelConfiguration(configPath : String, configuration : String) : String
            writeKernelConfiguration(configPath: configPath, configuration: configuration)
            runKernelConfigTarget(configPath: configPath, target: Settings::Default::KernelConfigTargets[:normalize])
            return KernelDependencySolver.readKernelConfiguration(configPath: configPath)
        end

        # Reads the architecture using Settings' host/target selection.
        # Example: a build under a separate root uses that root's target architecture.
        def kernelConfigurationArchitecture : String
            return @settings.systemTargetArchitecture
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
                    message += "\n#{detail}"
                end

                raise IO::Error.new(message)
            end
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
        end

        # Quotes a file path for ISM's shell command runner.
        # Example: a directory containing spaces stays a single argument.
        private def quoteKernelCommandPath(path : String) : String
            return "'" + path.gsub("'") { "'\\''" } + "'"
        end

        def buildKernel
            makeCommand = kernelMakeCommand
            requestedCommands = "#{makeCommand} modules_prepare && #{makeCommand} && #{makeCommand} modules_install && #{makeCommand} install"
            path = quoteKernelCommandPath(path: kernelPathForCommand(path: kernelSourcesPath))

            process = runSystemCommand( command: requestedCommands,
                                        asRoot: true,
                                        path: path)

            if !process.success?
                ISM::Core::Notification.runSystemCommandError(requestedCommands, path)
                exitProgram(code: 1)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "buildKernel",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def installKernel
            bootDirectory = File.join(@settings.rootPath, "boot")
            version = mainKernelVersion
            systemMap = quoteKernelCommandPath(path: kernelPathForCommand(path: File.join(bootDirectory, "System.map-linux-#{version}")))
            kernelImage = quoteKernelCommandPath(path: kernelPathForCommand(path: File.join(bootDirectory, "vmlinuz-linux-#{version}")))
            installedConfig = quoteKernelCommandPath(path: kernelPathForCommand(path: installedKernelConfigPath))
            requestedCommands = "mv System.map #{systemMap} && mv vmlinux #{kernelImage} && cp .config #{installedConfig}"
            path = quoteKernelCommandPath(path: kernelPathForCommand(path: kernelSourcesPath))

            process = runSystemCommand( command: requestedCommands,
                                        asRoot: true,
                                        path: path)

            if !process.success?
                ISM::Core::Notification.runSystemCommandError(requestedCommands, path)
                exitProgram(code: 1)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "installKernel",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def mainKernelName : String
            return selectedKernel.versionName.downcase
        end

        def mainKernelHeadersName : String
            return "#{selectedKernel.name.downcase}-headers-#{selectedKernel.version.downcase}"
        end

        def mainKernelVersion : String
            return selectedKernel.version
        end

        def kernelSourcesPath : String
            return File.join(@settings.rootPath, "usr", "src", mainKernelName) + "/"
        end

        def kernelConfigPath : String
            return File.join(kernelSourcesPath, ".config")
        end

    end

end
