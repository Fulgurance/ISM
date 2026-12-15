module ISM

    class CommandLine

        Default::Options = [ ISM::Option::Version.new,
                             ISM::Option::Software.new,
                             ISM::Option::System.new,
                             ISM::Option::Port.new,
                             ISM::Option::Security.new,
                             ISM::Option::Settings.new,
                             ISM::Option::Tools.new]

        def initialize
            initialize(options: Default::Options)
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
            when ISM::Option::Software::Search, ISM::Option::Software::ShowPatches, ISM::Option::System::Component::List
                return [ISM::Core::OperationGuard::Default::Resource::Settings, ISM::Core::OperationGuard::Default::Resource::Catalogue, ISM::Core::OperationGuard::Default::Resource::Installed]
            when ISM::Option::Port::Search, ISM::Option::Security::ShowSecurityMap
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
            when ISM::Option::Software::Search, ISM::Option::Software::ShowPatches, ISM::Option::System::Component::List
                loadReadOnlySoftwareDatabases
            when ISM::Option::Security::ShowSecurityMap
                # The map belongs to the catalogue. Installed records can remain in use.
                if ARGV.size == 3
                    if Dir.exists?(File.join(@settings.rootPath, Path::SoftwaresDirectory))
                        loadSoftwareDatabase
                    end

                    if Dir.exists?(File.join(@settings.rootPath, Path::PortsDirectory))
                        loadPortsDatabase
                    end
                end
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

    end

end
