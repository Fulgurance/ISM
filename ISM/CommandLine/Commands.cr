module ISM

    class CommandLine

        def initialize
            initialize(options: Default::Options)
        end

        def prepareWorkingDirectory(option : CommandLine::Option, arguments : Array(String))
            Dir.current
        rescue error : File::AccessDeniedError | File::NotFoundError
            # Crystal also inspects the current directory for absolute glob patterns.
            case option
            when ISM::Option::Port::Open
                source = arguments[2]?
                relative = source && !source.starts_with?('/') && !ISM::Option::Port::Open::Default::RemoteSourcePattern.matches?(source)
            when ISM::Option::Software::AddPatch
                relative = arguments[3]?.try { |path| !path.starts_with?('/') }
            when ISM::Option::Security::Keyring::Add
                source = arguments[3]?
                relative = source && !source.starts_with?('/') && !Core::Security::Keyring::Default::ImportUrlPattern.matches?(source)
            end
            if relative
                Core::Notification.error("ISM cannot access the current directory.", nil, action: "Specify an absolute path.")
                exitProgram(code: Core::ExitCode::InvalidArgument)
            end
            Dir.cd("/")
        end

        # Component help uses the read-only target profile to discover supported actions.
        # Example: "help plan clean" must never execute the cleanup action.
        def operationOption(arguments : Array(String)) : CommandLine::Option?
            command = arguments.first?
            explicitHelp = command.try(&.downcase) == ISM::Option::Help::Default::LongText || command == ISM::Option::Help::Default::ShortText
            index = explicitHelp ? 1 : 0

            if index == arguments.size || (explicitHelp && arguments[index].downcase == ISM::Option::Help::Default::LongText)
                showCommandList
                return nil
            end

            options = @options
            parent = nil

            loop do
                argument = arguments[index]
                option = options.find { |entry| entry.matches(argument: argument) }

                if parent.is_a?(ISM::Option::Security::Scope) && !option && index + 1 == arguments.size
                    if explicitHelp
                        parent.showSubjectHelp(subject: argument)
                        return nil
                    end

                    return parent
                end

                subjectProvided = false

                if !option && parent && !argument.empty? && !argument.starts_with?('-') && options.any?(&.subjectFirst)
                    action = arguments[index + 1]?

                    unless action
                        if parent.is_a?(ISM::Option::Component)
                            return ISM::Option::Component::Show.new(parent: parent, subject: argument)
                        end

                        parent.showSubjectHelp(subject: argument)
                        return nil
                    end

                    option = options.find { |entry| entry.subjectFirst && entry.matches(argument: action) }

                    unless option
                        Core::Notification.unknownArgumentError(action)

                        if parent.is_a?(ISM::Option::Component)
                            return ISM::Option::Component::Show.new(parent: parent, subject: argument, invalid: true)
                        end

                        parent.showSubjectHelp(subject: argument)
                        exitProgram(code: Core::ExitCode::InvalidArgument)
                    end

                    if explicitHelp || arguments.size - index - 1 < option.minimumArguments
                        if parent.is_a?(ISM::Option::Component)
                            return ISM::Option::Component::Show.new(parent: parent, subject: argument, selected: option)
                        end

                        parent.showSubjectHelp(subject: argument, selected: option)
                        return nil
                    end

                    subjectProvided = true
                    index += 1
                end

                unless option
                    invalidCommand(parent: parent, argument: argument)
                end

                # Handlers and resource locks consume canonical names. Leave all values untouched.
                if arguments[index] != option.shortText
                    arguments[index] = option.longText
                end

                index += 1

                if option.options.empty?
                    count = arguments.size - index

                    if subjectProvided && !option.optionalSubject
                        count += 1
                    end

                    return checkedAction(option: option, count: count, explicitHelp: explicitHelp, subjectProvided: subjectProvided)
                end

                if index == arguments.size
                    if option.is_a?(ISM::Option::Security::Scope) && !explicitHelp
                        return option
                    end

                    option.showHelp
                    return nil
                end

                parent = option
                options = option.options
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Only a complete action can reach the execution and locking code.
        # Example: install accepts several names, while update accepts none.
        private def checkedAction(option : Option, count : Int32, explicitHelp : Bool, subjectProvided : Bool) : Option?
            if explicitHelp
                option.showHelp
                return nil
            end

            if (option.is_a?(ISM::Option::Tools::ShowCompilationPolicyHistory) && count > 1) ||
               (option.is_a?(ISM::Option::Security::Show) && count > 1) ||
               (option.is_a?(ISM::Option::Storage::Show) && count > 1) ||
               (option.is_a?(ISM::Option::Software::ShowConfigurationHistory) && count > 1) ||
               (option.is_a?(ISM::Option::Software::SetConfiguration) && count > 3) ||
               (count > option.minimumArguments && !option.multiple) || (option.is_a?(ISM::Option::Tools::ShowCompilationPolicyHistory) && count > 1) || ((option.is_a?(ISM::Option::Tools::CompileDependencyGraphs) || option.is_a?(ISM::Option::Tools::GenerateCompilationPolicy)) && count > 2)
                option.showHelp
                exit ISM::Core::ExitCode::InvalidArgument
            end

            if count < option.minimumArguments || (!option.optionalSubject && option.subjectFirst != subjectProvided)
                option.showHelp
                return nil
            end

            return option
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Show the available names at the level where the lookup failed.
        private def invalidCommand(parent : Option?, argument : String) : NoReturn
            Core::Notification.unknownArgumentError(argument)

            if parent
                parent.showHelp
            else
                showCommandList
            end

            exit ISM::Core::ExitCode::InvalidArgument
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def showCommandList
            ISM::Option::Help.new(options: @options).showHelp
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Lists the shared files each read-only action needs while it runs.
        def readOperationResources(option : CommandLine::Option?) : Array(Core::OperationGuard::Default::Resource)?
            case option
            when ISM::Option::Tools::ShowCompilationPolicyHistory, ISM::Option::Tools::GenerateCompilationPolicy
                return [Core::OperationGuard::Default::Resource::Settings, Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Environment::Action
                if {ISM::Option::Environment::Default::Show, ISM::Option::Environment::Default::Search}.includes?(option.longText)
                    return [Core::OperationGuard::Default::Resource::Settings, Core::OperationGuard::Default::Resource::Catalogue, Core::OperationGuard::Default::Resource::Installed]
                end
                return nil
            when ISM::Option::Plan::Show
                return [Core::OperationGuard::Default::Resource::Settings, Core::OperationGuard::Default::Resource::Catalogue, Core::OperationGuard::Default::Resource::Installed]
            when ISM::Option::Software::ShowConfigurationHistory, ISM::Option::Software::ShowConfiguration, ISM::Option::Software::SearchConfiguration,
                 ISM::Option::Software::ShowExcludedDependencies,
                 ISM::Option::Software::ShowAdditionalDependencies, ISM::Option::Software::ShowBuildEnvironment,
                 ISM::Option::Security::Syscall::Usage, ISM::Option::Security::History, ISM::Option::Security::Verify, ISM::Option::Security::Audit, ISM::Option::Software::ShowVulnerabilities, ISM::Option::Software::Show, ISM::Option::Software::Search, ISM::Option::Software::ShowPatches, ISM::Option::Component::Show, ISM::Option::Component::Search, ISM::Option::Implementation::Show
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Installed]
            when ISM::Option::Security::Syscall::Show, ISM::Option::Security::Syscall::Search, ISM::Option::Port::Search, ISM::Option::Software::ShowSecurityMap
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Security::Scope, ISM::Option::Security::Show, ISM::Option::Security::Profile::Show, ISM::Option::Security::Profile::List,
                 ISM::Option::Storage::Show, ISM::Option::Settings::Show, ISM::Option::Software::ShowBlacklist
                return [ISM::Core::OperationGuard::Default::Resource::Settings]
            when ISM::Option::Security::Keyring::List
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Keyring]
            when ISM::Option::Kernel::Search
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Kernel]
            when ISM::Option::Version::Show
                return [ISM::Core::OperationGuard::Default::Resource::Version]
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # All writers share the host guard. These resources also exclude affected readers.
        def writeOperationResources(option : CommandLine::Option?, arguments : Array(String)) : Array(ISM::Core::OperationGuard::Default::Resource)
            firstArgument = arguments.first?

            if option.is_a?(ISM::Option::Storage::Plan) || firstArgument == ISM::Option::Settings::Default::ShortText || firstArgument == ISM::Option::Settings::Default::LongText
                return [ISM::Core::OperationGuard::Default::Resource::Settings]
            end

            case option
            when ISM::Option::Tools::DetectCompilationPolicy, ISM::Option::Tools::TestCompilationPolicy, ISM::Option::Environment::Action, ISM::Option::Software::SetConfiguration, ISM::Option::Software::ResetConfiguration, ISM::Option::Software::EditConfiguration, ISM::Option::Software::ReviewConfiguration
                return [Core::OperationGuard::Default::Resource::Settings, Core::OperationGuard::Default::Resource::Catalogue, Core::OperationGuard::Default::Resource::Installed]
            when ISM::Option::Tools::CompileDependencyGraphs, ISM::Option::Software::Blacklist, ISM::Option::Software::Unblacklist,
                 ISM::Option::Software::SetBuildVariable, ISM::Option::Software::UnsetBuildVariable,
                 ISM::Option::Software::ExcludeDependency, ISM::Option::Software::RestoreDependency,
                 ISM::Option::Software::ResetBuildEnvironment, ISM::Option::Software::AddDependency, ISM::Option::Software::RemoveDependency
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Port::Open
                return [Core::OperationGuard::Default::Resource::Settings, Core::OperationGuard::Default::Resource::Catalogue,
                        Core::OperationGuard::Default::Resource::Kernel, Core::OperationGuard::Default::Resource::Keyring]
            when ISM::Option::Port::Close,
                 ISM::Option::Software::AddPatch, ISM::Option::Software::DeletePatch
                return [ISM::Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Software::EnableOption, ISM::Option::Software::DisableOption,
                 ISM::Option::Software::SelectDependency
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue]
            when ISM::Option::Port::Synchronize, ISM::Option::Component::Enable, ISM::Option::Component::Disable, ISM::Option::Component::SetDefault, ISM::Option::Component::SetupAll
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Kernel]
            when ISM::Option::Plan::Resolve, ISM::Option::Plan::Update, ISM::Option::Software::Install, ISM::Option::Software::Update,
                 ISM::Option::Software::Uninstall, ISM::Option::Plan::Clean,
                 ISM::Option::Kernel::Change
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Kernel]
            when ISM::Option::Security::LockSystem, ISM::Option::Security::UnlockSystem
                return Array(ISM::Core::OperationGuard::Default::Resource).new
            when ISM::Option::Security::Keyring::Add, ISM::Option::Security::Keyring::Delete
                return [ISM::Core::OperationGuard::Default::Resource::Keyring]
            when ISM::Option::Version::Switch
                return ISM::Core::OperationGuard::Default::Resource.values.reject { |entry| entry.installed? }
            else
                # Reserve all writable resources for an unclassified command.
                return ISM::Core::OperationGuard::Default::Resource.values.reject { |entry| entry.installed? }
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Loads only the files used by a query. Missing databases have no entries yet.
        def startReadOnly(option : CommandLine::Option)
            @readOnly = true

            if option.is_a?(ISM::Option::Tools::ShowCompilationPolicyHistory)
                option.start
                return
            end

            if option.is_a?(ISM::Option::Tools::GenerateCompilationPolicy)
                unless @localRecipe
                    @hostSettings = Settings.loadConfiguration
                    loadSoftwareDatabase
                end

                option.start
                return
            end

            if !option.is_a?(ISM::Option::Version::Show)
                @hostSettings = Settings.loadConfiguration
            end

            if targetQuery(option: option)
                return
            end

            if option.is_a?(ISM::Option::Component::Show) && option.contextual?
                option.showContext(root: @hostSettings.targetPath)
                return
            end

            case option
            when ISM::Option::Security::Syscall::Usage, ISM::Option::Security::History, ISM::Option::Security::Verify
                Storage::Registry.verify
                loadConfigurationOwners
                Integrity.checkInventory(softwares: @installedSoftwares)
            when ISM::Option::Environment::Action
                loadReadOnlySoftwareDatabases
            when ISM::Option::Plan::Show
                loadConfigurationOwners
                loadFavouriteSelection
            when ISM::Option::Software::ShowConfigurationHistory, ISM::Option::Software::ShowConfiguration, ISM::Option::Software::SearchConfiguration
                loadConfigurationOwners
            when ISM::Option::Software::ShowExcludedDependencies,
                 ISM::Option::Software::ShowAdditionalDependencies, ISM::Option::Software::ShowBuildEnvironment,
                 ISM::Option::Security::Audit, ISM::Option::Software::ShowVulnerabilities, ISM::Option::Software::Show, ISM::Option::Software::Search, ISM::Option::Software::ShowPatches, ISM::Option::Component::Show, ISM::Option::Component::Search, ISM::Option::Implementation::Show
                loadReadOnlySoftwareDatabases
            when ISM::Option::Software::ShowSecurityMap
                # The map belongs to the catalogue. Installed records can remain in use.
                if ARGV.size == 3
                    if Dir.exists?(File.join(@hostSettings.targetPath, Path::SoftwaresDirectory))
                        loadSoftwareDatabase
                    end

                    if Dir.exists?(File.join(@hostSettings.targetPath, Path::PortsDirectory))
                        loadPortsDatabase
                    end
                end
            when ISM::Option::Security::Syscall::Show, ISM::Option::Security::Syscall::Search, ISM::Option::Port::Search
                if Dir.exists?(File.join(@hostSettings.targetPath, Path::PortsDirectory))
                    loadPortsDatabase
                end
            end

            if option.is_a?(ISM::Option::Component::Show) && ARGV.size == 2
                @systemInformation = SystemInformation.loadConfiguration(createMissing: false)
            end

            executeOption(option: option)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep pending owners for collision checks. Only completed records can be selected.
        private def loadConfigurationOwners
            if Dir.exists?(File.join(@hostSettings.targetPath, Path::InstalledSoftwaresDirectory))
                loadInstalledSoftwareDatabase
            end
            loadPendingSoftwareInstallations
            if @installedSoftwares.any? { |software| software.name.empty? }
                raise IO::Error.new(Software::Configuration::Default::UnknownOwner)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def loadReadOnlySoftwareDatabases
            if Dir.exists?(File.join(@hostSettings.targetPath, Path::SoftwaresDirectory))
                loadSoftwareDatabase
            end

            unless @planningRoot
                if Dir.exists?(File.join(@hostSettings.targetPath, Path::InstalledSoftwaresDirectory))
                    loadInstalledSoftwareDatabase
                end

                loadPendingSoftwareInstallations
                @installedSoftwares.reject! do |software|
                    @pendingSoftwareInstallations.includes?(software.fullVersionName)
                end
            end

            if Dir.exists?(File.join(@hostSettings.targetPath, Path::PortsDirectory))
                loadPortsDatabase
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def requirePorts
            folder = File.join(@hostSettings.targetPath, Path::SoftwaresDirectory)

            if Dir.exists?(folder) && Dir.children(folder).any? do |entry|
                !entry.starts_with?(".") && !entry.starts_with?(ISM::Port::Default::OpeningDirectoryPrefix) &&
                    File.file?(File.join(folder, entry, Filename::Information))
            end
                return
            end

            raise ArgumentError.new(Component::Registry::Default::NoPorts)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def start(option : Option)
            @hostSettings = Settings.loadConfiguration(createMissing: false)

            case option
            when ISM::Option::Security::Change, ISM::Option::Security::Profile::Apply
                scope = option.is_a?(ISM::Option::Security::Profile::Apply) ? ARGV.last : scopedName

                if scope.downcase == Core::Security::Policy::Default::Target
                    configureTarget(option: option)
                else
                    executeOption(option: option)
                end

                return
            when ISM::Option::Security::Profile::Delete, ISM::Option::Security::Profile::Save,
                 ISM::Option::Storage::Plan, ISM::Option::Settings::SetTargetPath
                executeOption(option: option)
                return
            end

            if targetCommand(option: option)
                return
            end

            case option
            when ISM::Option::Plan::Resolve, ISM::Option::Plan::Update, ISM::Option::Software::Install, ISM::Option::Software::Update,
                 ISM::Option::Component::Enable, ISM::Option::Component::Disable, ISM::Option::Component::SetDefault, ISM::Option::Component::SetupAll
                requirePorts
            end

            if option.is_a?(ISM::Option::Plan::Resolve) || option.is_a?(ISM::Option::Software::Install) || option.is_a?(ISM::Option::Software::Update) || option.is_a?(ISM::Option::Plan::Update)
                if Storage::Registry.pending
                    raise ArgumentError.new(Storage::Default::Pending)
                end

                unless Storage::Registry.register(target: Storage::Registry.root)
                    return
                end
            end

            Storage::Registry.verify

            case option
            when ISM::Option::Software::SetConfiguration, ISM::Option::Software::ResetConfiguration, ISM::Option::Software::EditConfiguration, ISM::Option::Software::ReviewConfiguration
                @hostSettings = Settings.loadConfiguration
                loadConfigurationOwners
                executeOption(option: option)
                return
            when ISM::Option::Tools::CompileDependencyGraphs
                @readOnly = true

                @hostSettings = Settings.loadConfiguration(createMissing: false)

                if Dir.exists?(File.join(@hostSettings.targetPath, Path::SoftwaresDirectory))
                    loadSoftwareDatabase
                end
                executeOption(option: option)
                return
            when ISM::Option::Software::Blacklist, ISM::Option::Software::Unblacklist,
                 ISM::Option::Software::SetBuildVariable, ISM::Option::Software::UnsetBuildVariable,
                 ISM::Option::Software::ExcludeDependency, ISM::Option::Software::RestoreDependency,
                 ISM::Option::Software::ResetBuildEnvironment, ISM::Option::Software::AddDependency, ISM::Option::Software::RemoveDependency
                @hostSettings = Settings.loadConfiguration

                if Dir.exists?(File.join(@hostSettings.targetPath, Path::SoftwaresDirectory))
                    loadSoftwareDatabase
                end
                executeOption(option: option)
                return
            end

            if option.is_a?(ISM::Option::Tools::DetectCompilationPolicy) || option.is_a?(ISM::Option::Tools::TestCompilationPolicy)
                if @hostSettings.compilationAnalysis == Core::Security::Policy::Default::Off
                    raise ArgumentError.new(Core::Measurement::Default::Disabled)
                end

                @readOnly = true

                Storage::Registry.verify
                loadSystemInformationFile
                loadSoftwareDatabase
                loadInstalledSoftwareDatabase
                loadPendingSoftwareInstallations
                loadPortsDatabase
                loadMirrorsDatabase
                option.start
                return
            end

            loadSettingsFiles
            loadSystemInformationFile
            loadBaseDirectories

            # Port operations validate their own checkout. Opening a port needs no software inventory.
            if option.is_a?(ISM::Option::Port::Open) || option.is_a?(ISM::Option::Port::Synchronize) || option.is_a?(ISM::Option::Port::Close)
                loadPortsDatabase
                executeOption(option: option)
                return
            end

            loadKernelOptionDatabase
            loadNeededKernelOptions
            loadSoftwareDatabase
            loadInstalledSoftwareDatabase
            loadPendingSoftwareInstallations
            loadPortsDatabase
            loadMirrorsDatabase
            loadFavouriteGroupsDatabase
            if favouriteReceipts.any?
                updateInstalledRecords do
                    recoverFavourites
                end
            end
            executeOption(option: option)

            rescue exception
                ISM::Error.report(exception)
        end

        private def retryComponentDefaults(port : String? = nil)
            unless @registry.awaitingDefaults(port: port)
                return
            end

            loadSoftwareDatabase

            if !@planningRoot && Dir.exists?(File.join(@hostSettings.targetPath, Path::InstalledSoftwaresDirectory))
                loadInstalledSoftwareDatabase
            end

            @registry.setupAll(automatic: true)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Execute the same action used to select resource locks.
        private def executeOption(option : Option)
            # Keep arbitrary build values out of terminal control sequences.
            if {ISM::Option::Security::Default::LongText, ISM::Option::Security::Default::ShortText}.includes?(ARGV.first?) ||
               option.is_a?(ISM::Option::Storage::Plan) || option.is_a?(ISM::Option::Storage::Show) || option.is_a?(ISM::Option::Settings::SetTargetPath) ||
               option.is_a?(ISM::Option::Software::ReviewConfiguration) || option.is_a?(ISM::Option::Software::ShowConfigurationHistory) ||
               option.is_a?(ISM::Option::Environment::Action) || option.is_a?(ISM::Option::Software::SetConfiguration) || option.is_a?(ISM::Option::Software::ExcludeDependency) || option.is_a?(ISM::Option::Software::RestoreDependency) ||
               option.is_a?(ISM::Option::Software::ShowExcludedDependencies) ||
               option.is_a?(ISM::Option::Software::AddDependency) || option.is_a?(ISM::Option::Software::RemoveDependency) ||
               option.is_a?(ISM::Option::Software::SetBuildVariable) || option.is_a?(ISM::Option::Tools::CompileDependencyGraphs)
                setTerminalTitle("#{Default::Name.capitalize} #{option.longText}")
            else
                setTerminalTitle("#{Default::Name.capitalize} #{ARGV.join(" ")}")
            end
            option.start

            case option
            when ISM::Option::Port::Open
                if port = option.openedPort
                    retryComponentDefaults(port: port)
                end
            when ISM::Option::Port::Synchronize
                retryComponentDefaults
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            resetTerminalTitle
        end

    end
end
