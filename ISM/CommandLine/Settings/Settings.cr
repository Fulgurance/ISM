module ISM

    class CommandLine

        class Settings

            include ISM::Core::Data::Exportable
            alias Controls = ISM::Core::Security::Policy::Default

            #Generic parameters
            getter    targetPath : String
            getter    defaultMirror : String
            getter    securityPolicy : String
            getter    securitySeverity : String
            property dependencyIntegrity : String
            property fallbackRules : String
            property vulnerabilityChecks : String
            property catalogueFreshness : String
            property filesystemIsolation : String
            property processIsolation : String
            property networkIsolation : String
            property resourceRestrictions : String
            property systemCallFiltering : String
            property individualCompilationPolicies : String
            property individualArgumentRestrictions : String
            property compilationMeasurement : String
            property compilationAnalysis : String
            property dependencyPreverification : String
            property kernelDependencyVerification : String
            property workspaceIntegrity : String
            property storageRecovery : String
            property recoveryPath : String
            property securityProfile : String
            getter    buildKernelOptionsAsModule : Bool
            getter    autoBuildKernel : Bool
            getter    autoDeployServices : Bool
            getter    buildJobs : String
            getter    memoryPerJob : String
            getter    parallelism : String
            getter    buildOptions : String
            getter    compilationCheckpoints : Bool
            getter    retainFailedWorkspaces : Bool
            getter    sourcePreparation : String
            getter    downloadParallelism : String

            #Host related parameters
            getter    architecture : String
            getter    vendor : String
            getter    operatingSystem : String
            getter    abi : String
            getter    triplet : String
            getter    systemName : String
            getter    systemFullName : String
            getter    systemId : String
            getter    systemRelease : String
            getter    systemCodeName : String
            getter    systemDescription : String
            getter    systemVersion : String
            getter    systemVersionId : String
            getter    systemAnsiColor : String
            getter    systemCpeName : String
            getter    systemHomeUrl : String
            getter    systemSupportUrl : String
            getter    systemBugReportUrl : String
            getter    systemPrivacyPolicyUrl : String
            getter    systemBuildId : String
            getter    systemVariant : String
            getter    systemVariantId : String

            def self.fromData(content : String, source : String)
                return fromData(Core::FieldInf.new(content, source).settings)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def writeData(io : IO, depth : Int32 = 0)
                native = String.build { |buffer| super(buffer, 0) }
                Core::FieldInf.new(native, self.class.name).writeSettings(io)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def initialize( #Generic parameters
                            @targetPath = Default::TargetPath,
                            @defaultMirror = Default::DefaultMirror,
                            @securityPolicy = Default::SecurityPolicy,
                            @securitySeverity = Default::SecuritySeverity,
                            @dependencyIntegrity = Controls::Off,
                            @fallbackRules = Controls::Equivalent,
                            @vulnerabilityChecks = Controls::Auto,
                            @catalogueFreshness = Controls::Required,
                            @filesystemIsolation = Controls::Off,
                            @processIsolation = Controls::Off,
                            @networkIsolation = Controls::Required,
                            @resourceRestrictions = Controls::Off,
                            @systemCallFiltering = Controls::Auto,
                            @individualCompilationPolicies = Controls::Off,
                            @individualArgumentRestrictions = Controls::Off,
                            @compilationMeasurement = Controls::Off,
                            @compilationAnalysis = Controls::Off,
                            @dependencyPreverification = Controls::Required,
                            @kernelDependencyVerification = Controls::Auto,
                            @workspaceIntegrity = Controls::Auto,
                            @storageRecovery = Controls::Auto,
                            @recoveryPath = Controls::Auto,
                            @securityProfile = String.new,
                            @buildKernelOptionsAsModule = Default::BuildKernelOptionsAsModule,
                            @autoBuildKernel = Default::AutoBuildKernel,
                            @autoDeployServices = Default::AutoDeployServices,
                            @buildJobs = Default::BuildJobs,
                            @memoryPerJob = Default::MemoryPerJob,
                            @parallelism = Default::Parallelism,
                            @buildOptions = Default::BuildOptions,
                            @compilationCheckpoints = true,
                            @retainFailedWorkspaces = false,
                            @sourcePreparation = Mirror::Default::Automatic,
                            @downloadParallelism = Mirror::Default::Automatic,

                            #Host related parameters
                            @architecture = Default::Architecture,
                            @vendor = Default::Vendor,
                            @operatingSystem = Default::OperatingSystem,
                            @abi = Default::Abi,
                            @triplet = Default::Triplet,
                            @systemName = Default::SystemName,
                            @systemFullName = Default::SystemFullName,
                            @systemId = Default::SystemId,
                            @systemRelease = Default::SystemRelease,
                            @systemCodeName = Default::SystemCodeName,
                            @systemDescription = Default::SystemDescription,
                            @systemVersion = Default::SystemVersion,
                            @systemVersionId = Default::SystemVersionId,
                            @systemAnsiColor = Default::SystemAnsiColor,
                            @systemCpeName = Default::SystemCpeName,
                            @systemHomeUrl = Default::SystemHomeUrl,
                            @systemSupportUrl = Default::SystemSupportUrl,
                            @systemBugReportUrl = Default::SystemBugReportUrl,
                            @systemPrivacyPolicyUrl = Default::SystemPrivacyPolicyUrl,
                            @systemBuildId = Default::SystemBuildId,
                            @systemVariant = Default::SystemVariant,
                            @systemVariantId = Default::SystemVariantId)
            end

            def self.filePath : String
                return "/#{Default::SettingsFilePath}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.checkDirectory(path : String, owner : String)
                info = File.info(path: path, follow_symlinks: false)

                unless info.directory? && info.owner_id == owner && (info.permissions.to_i & Default::SharedWriteMask).zero?
                    raise IO::Error.new(message: Default::UnsafeDirectory % path)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            # First use can precede both a mounted target and the catalogue.
            # Elevate only for missing directories below a protected, root-owned parent.
            private def self.prepareDirectory(path : String)
                directory = File.dirname(path: path)

                if path != filePath
                    unless Dir.exists?(directory)
                        Dir.mkdir_p(directory)
                    end

                    return
                end

                runtime = File.dirname(path: directory)
                service = Core::Security::Default::Id
                parent = File.dirname(path: runtime)

                checkDirectory(path: parent, owner: Default::RootOwner)

                if File.info?(path: runtime, follow_symlinks: false).try(&.owner_id) == service.to_s
                    checkDirectory(path: runtime, owner: service.to_s)

                    unless File.info?(path: directory, follow_symlinks: false)
                        Dir.mkdir(path: directory, mode: Default::HostDirectoryMode)
                    end
                else
                    unless File.info?(path: runtime, follow_symlinks: false)
                        Core::Security.runAsSuperUser(propagate: true) do
                            Dir.mkdir(path: runtime, mode: Default::HostDirectoryMode)
                        end
                    end

                    checkDirectory(path: runtime, owner: Default::RootOwner)

                    unless File.info?(path: directory, follow_symlinks: false)
                        Core::Security.runAsSuperUser(propagate: true) do
                            Dir.mkdir(path: directory, mode: Default::HostDirectoryMode)
                            File.chown(path: directory, uid: service, gid: service)
                        end
                    end
                end

                checkDirectory(path: directory, owner: service.to_s)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.generateConfiguration(path = filePath)
                prepareDirectory(path: path)

                Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

                rescue exception
                    ISM::Error.report(exception,
                                      message: (ISM::CommandLine::Settings::Default::FailedToGenerateTheConfigurationFileAtText % {path}))
            end

            def self.loadConfiguration(path = filePath, createMissing : Bool = !Ism.readOnly)
                if !File.exists?(path)
                    if !createMissing
                        return new
                    end

                    generateConfiguration(path)
                end

                settings = readData(path)

                unless settings.sourcePreparation.in?(Mirror::Default::Automatic, Mirror::Default::Complete) &&
                       (settings.downloadParallelism == Mirror::Default::Automatic || settings.downloadParallelism.matches?(/\A(?:[1-9]|1[0-6])\z/))
                    raise ArgumentError.new(Mirror::Default::SettingsError)
                end

                Core::Parallelism.validate(settings: settings)

                if !Default::BuildJobsFilter.matches?(settings.buildJobs(forTarget: false))
                    raise ArgumentError.new(Default::ErrorBuildJobsInvalidValueAdviceText)
                end

                Core::Security::Policy.validate(settings: settings)

                return settings

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::LoadConfigurationFileFailure % path)
            end

            def self.writeConfiguration(#File path
                                        path : String,

                                        #Generic parameters
                                        targetPath : String,
                                        defaultMirror : String,
                                        securityPolicy : String,
                                        securitySeverity : String,
                                        dependencyIntegrity : String,
                                        fallbackRules : String,
                                        vulnerabilityChecks : String,
                                        catalogueFreshness : String,
                                        filesystemIsolation : String,
                                        processIsolation : String,
                                        networkIsolation : String,
                                        resourceRestrictions : String,
                                        systemCallFiltering : String,
                                        individualCompilationPolicies : String,
                                        individualArgumentRestrictions : String,
                                        compilationMeasurement : String,
                                        compilationAnalysis : String,
                                        dependencyPreverification : String,
                                        kernelDependencyVerification : String,
                                        workspaceIntegrity : String,
                                        storageRecovery : String,
                                        recoveryPath : String,
                                        securityProfile : String,
                                        buildKernelOptionsAsModule : Bool,
                                        autoBuildKernel : Bool,
                                        autoDeployServices : Bool,
                                        buildJobs : String,
                                        memoryPerJob : String,
                                        parallelism : String,
                                        buildOptions : String,
                                        compilationCheckpoints : Bool,
                                        retainFailedWorkspaces : Bool,
                                        sourcePreparation : String,
                                        downloadParallelism : String,

                                        #Host related parameters
                                        architecture : String,
                                        vendor : String,
                                        operatingSystem : String,
                                        abi : String,
                                        triplet : String,
                                        systemName : String,
                                        systemFullName : String,
                                        systemId : String,
                                        systemRelease : String,
                                        systemCodeName : String,
                                        systemDescription : String,
                                        systemVersion : String,
                                        systemVersionId : String,
                                        systemAnsiColor : String,
                                        systemCpeName : String,
                                        systemHomeUrl : String,
                                        systemSupportUrl : String,
                                        systemBugReportUrl : String,
                                        systemPrivacyPolicyUrl : String,
                                        systemBuildId : String,
                                        systemVariant : String,
                                        systemVariantId : String)

                settings = self.new(#Generic parameters
                            targetPath: targetPath,
                            defaultMirror: defaultMirror,
                            securityPolicy: securityPolicy,
                            securitySeverity: securitySeverity,
                            dependencyIntegrity: dependencyIntegrity,
                            fallbackRules: fallbackRules,
                            vulnerabilityChecks: vulnerabilityChecks,
                            catalogueFreshness: catalogueFreshness,
                            filesystemIsolation: filesystemIsolation,
                            processIsolation: processIsolation,
                            networkIsolation: networkIsolation,
                            resourceRestrictions: resourceRestrictions,
                            systemCallFiltering: systemCallFiltering,
                            individualCompilationPolicies: individualCompilationPolicies,
                            individualArgumentRestrictions: individualArgumentRestrictions,
                            compilationMeasurement: compilationMeasurement,
                            compilationAnalysis: compilationAnalysis,
                            dependencyPreverification: dependencyPreverification,
                            kernelDependencyVerification: kernelDependencyVerification,
                            workspaceIntegrity: workspaceIntegrity,
                            storageRecovery: storageRecovery,
                            recoveryPath: recoveryPath,
                            securityProfile: securityProfile,
                            buildKernelOptionsAsModule: buildKernelOptionsAsModule,
                            autoBuildKernel: autoBuildKernel,
                            autoDeployServices: autoDeployServices,
                            buildJobs: buildJobs,
                            memoryPerJob: memoryPerJob,
                            parallelism: parallelism,
                            buildOptions: buildOptions,
                            compilationCheckpoints: compilationCheckpoints,
                            retainFailedWorkspaces: retainFailedWorkspaces,
                            sourcePreparation: sourcePreparation,
                            downloadParallelism: downloadParallelism,

                            #Host related parameters
                            architecture: architecture,
                            vendor: vendor,
                            operatingSystem: operatingSystem,
                            abi: abi,
                            triplet: triplet,
                            systemName: systemName,
                            systemFullName: systemFullName,
                            systemId: systemId,
                            systemRelease: systemRelease,
                            systemCodeName: systemCodeName,
                            systemDescription: systemDescription,
                            systemVersion: systemVersion,
                            systemVersionId: systemVersionId,
                            systemAnsiColor: systemAnsiColor,
                            systemCpeName: systemCpeName,
                            systemHomeUrl: systemHomeUrl,
                            systemSupportUrl: systemSupportUrl,
                            systemBugReportUrl: systemBugReportUrl,
                            systemPrivacyPolicyUrl: systemPrivacyPolicyUrl,
                            systemBuildId: systemBuildId,
                            systemVariant: systemVariant,
                            systemVariantId: systemVariantId)


                if path != filePath && Ism.requestedTargetSettings
                    Ism.requestedTargetSettings = settings
                    return
                end

                prepareDirectory(path: path)
                Core::OperationGuard.publishConfiguration(path: path, configuration: settings)

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::WriteConfigurationFileFailure % path)
            end

            def storeProtections
                Core::Security::Policy.validate(settings: self)
                writeHostConfiguration
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def writeHostConfiguration
                self.class.writeConfiguration(  #File path
                                                self.class.filePath,

                                                #Generic parameters
                                                @targetPath,
                                                @defaultMirror,
                                                @securityPolicy,
                                                @securitySeverity,
                                                @dependencyIntegrity,
                                                @fallbackRules,
                                                @vulnerabilityChecks,
                                                @catalogueFreshness,
                                                @filesystemIsolation,
                                                @processIsolation,
                                                @networkIsolation,
                                                @resourceRestrictions,
                                                @systemCallFiltering,
                                                @individualCompilationPolicies,
                                                @individualArgumentRestrictions,
                                                @compilationMeasurement,
                                                @compilationAnalysis,
                                                @dependencyPreverification,
                                                @kernelDependencyVerification,
                                                @workspaceIntegrity,
                                                @storageRecovery,
                                                @recoveryPath,
                                                @securityProfile,
                                                @buildKernelOptionsAsModule,
                                                @autoBuildKernel,
                                                @autoDeployServices,
                                                @buildJobs,
                                                @memoryPerJob,
                                                @parallelism,
                                                @buildOptions,
                                                @compilationCheckpoints,
                                                @retainFailedWorkspaces,
                                                @sourcePreparation,
                                                @downloadParallelism,

                                                #Host related parameters
                                                @architecture,
                                                @vendor,
                                                @operatingSystem,
                                                @abi,
                                                @triplet,
                                                @systemName,
                                                @systemFullName,
                                                @systemId,
                                                @systemRelease,
                                                @systemCodeName,
                                                @systemDescription,
                                                @systemVersion,
                                                @systemVersionId,
                                                @systemAnsiColor,
                                                @systemCpeName,
                                                @systemHomeUrl,
                                                @systemSupportUrl,
                                                @systemBugReportUrl,
                                                @systemPrivacyPolicyUrl,
                                                @systemBuildId,
                                                @systemVariant,
                                                @systemVariantId)

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::WriteHostConfigurationFileFailure % self.class.filePath)
            end

            private def writeTargetConfiguration(   defaultMirror = targetConfiguration.defaultMirror,
                                            securityPolicy = targetConfiguration.securityPolicy,
                                            securitySeverity = targetConfiguration.securitySeverity,
                                            dependencyIntegrity = targetConfiguration.dependencyIntegrity,
                                            fallbackRules = targetConfiguration.fallbackRules,
                                            vulnerabilityChecks = targetConfiguration.vulnerabilityChecks,
                                            catalogueFreshness = targetConfiguration.catalogueFreshness,
                                            filesystemIsolation = targetConfiguration.filesystemIsolation,
                                            processIsolation = targetConfiguration.processIsolation,
                                            networkIsolation = targetConfiguration.networkIsolation,
                                            resourceRestrictions = targetConfiguration.resourceRestrictions,
                                            systemCallFiltering = targetConfiguration.systemCallFiltering,
                                            individualCompilationPolicies = targetConfiguration.individualCompilationPolicies,
                                            individualArgumentRestrictions = targetConfiguration.individualArgumentRestrictions,
                                            compilationMeasurement = targetConfiguration.compilationMeasurement,
                                            compilationAnalysis = targetConfiguration.compilationAnalysis,
                                            dependencyPreverification = targetConfiguration.dependencyPreverification,
                                            kernelDependencyVerification = targetConfiguration.kernelDependencyVerification,
                                            workspaceIntegrity = targetConfiguration.workspaceIntegrity,
                                            storageRecovery = targetConfiguration.storageRecovery,
                                            recoveryPath = targetConfiguration.recoveryPath,
                                            securityProfile = targetConfiguration.securityProfile,
                                            buildKernelOptionsAsModule = targetConfiguration.buildKernelOptionsAsModule,
                                            autoBuildKernel = targetConfiguration.autoBuildKernel,
                                            autoDeployServices = targetConfiguration.autoDeployServices,
                                            buildJobs = targetConfiguration.buildJobs,
                                            memoryPerJob = targetConfiguration.memoryPerJob,
                                            parallelism = targetConfiguration.parallelism,
                                            buildOptions = targetConfiguration.buildOptions,
                                            compilationCheckpoints = targetConfiguration.compilationCheckpoints,
                                            retainFailedWorkspaces = targetConfiguration.retainFailedWorkspaces,
                                            sourcePreparation = targetConfiguration.sourcePreparation,
                                            downloadParallelism = targetConfiguration.downloadParallelism,
                                            architecture = targetConfiguration.architecture,
                                            vendor = targetConfiguration.vendor,
                                            operatingSystem = targetConfiguration.operatingSystem,
                                            abi = targetConfiguration.abi,
                                            triplet = targetConfiguration.triplet,
                                            systemName = targetConfiguration.systemName,
                                            systemFullName = targetConfiguration.systemFullName,
                                            systemId = targetConfiguration.systemId,
                                            systemRelease = targetConfiguration.systemRelease,
                                            systemCodeName = targetConfiguration.systemCodeName,
                                            systemDescription = targetConfiguration.systemDescription,
                                            systemVersion = targetConfiguration.systemVersion,
                                            systemVersionId = targetConfiguration.systemVersionId,
                                            systemAnsiColor = targetConfiguration.systemAnsiColor,
                                            systemCpeName = targetConfiguration.systemCpeName,
                                            systemHomeUrl = targetConfiguration.systemHomeUrl,
                                            systemSupportUrl = targetConfiguration.systemSupportUrl,
                                            systemBugReportUrl = targetConfiguration.systemBugReportUrl,
                                            systemPrivacyPolicyUrl = targetConfiguration.systemPrivacyPolicyUrl,
                                            systemBuildId = targetConfiguration.systemBuildId,
                                            systemVariant = targetConfiguration.systemVariant,
                                            systemVariantId = targetConfiguration.systemVariantId)
                self.class.writeConfiguration(  #File path
                                                "#{@targetPath}#{Default::SettingsFilePath}",
                                                #Generic parameters
                                                Default::TargetPath,
                                                defaultMirror,
                                                securityPolicy,
                                                securitySeverity,
                                                dependencyIntegrity,
                                                fallbackRules,
                                                vulnerabilityChecks,
                                                catalogueFreshness,
                                                filesystemIsolation,
                                                processIsolation,
                                                networkIsolation,
                                                resourceRestrictions,
                                                systemCallFiltering,
                                                individualCompilationPolicies,
                                                individualArgumentRestrictions,
                                                compilationMeasurement,
                                                compilationAnalysis,
                                                dependencyPreverification,
                                                kernelDependencyVerification,
                                                workspaceIntegrity,
                                                storageRecovery,
                                                recoveryPath,
                                                securityProfile,
                                                buildKernelOptionsAsModule,
                                                autoBuildKernel,
                                                autoDeployServices,
                                                buildJobs,
                                                memoryPerJob,
                                                parallelism,
                                                buildOptions,
                                                compilationCheckpoints,
                                                retainFailedWorkspaces,
                                                sourcePreparation,
                                                downloadParallelism,
                                                architecture,
                                                vendor,
                                                operatingSystem,
                                                abi,
                                                triplet,
                                                systemName,
                                                systemFullName,
                                                systemId,
                                                systemRelease,
                                                systemCodeName,
                                                systemDescription,
                                                systemVersion,
                                                systemVersionId,
                                                systemAnsiColor,
                                                systemCpeName,
                                                systemHomeUrl,
                                                systemSupportUrl,
                                                systemBugReportUrl,
                                                systemPrivacyPolicyUrl,
                                                systemBuildId,
                                                systemVariant,
                                                systemVariantId)

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::WriteTargetConfigurationFileFailure % "#{@targetPath}#{Default::SettingsFilePath}")
            end

            #Generic methods
            def temporaryPath
                return "#{@targetPath}#{Path::TemporaryDirectory}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesPath
                return "#{@targetPath}#{Path::SourcesDirectory}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def toolsPath
                return "#{@targetPath}#{Path::ToolsDirectory}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def targetConfiguration
                if requested = Ism.requestedTargetSettings
                    return requested
                end

                path = "#{@targetPath}#{Default::SettingsFilePath}"

                return self.class.loadConfiguration(path)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            #Host/Target methods (Used by software installer API)

            def defaultMirror(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.defaultMirror
                else
                    return @defaultMirror
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def buildKernelOptionsAsModule(forTarget = true) : Bool
                if forTarget && @targetPath != "/"
                    return targetConfiguration.buildKernelOptionsAsModule
                else
                    return @buildKernelOptionsAsModule
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def autoBuildKernel(forTarget = true) : Bool
                if forTarget && @targetPath != "/"
                    return targetConfiguration.autoBuildKernel
                else
                    return @autoBuildKernel
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def autoDeployServices(forTarget = true) : Bool
                if forTarget && @targetPath != "/"
                    return targetConfiguration.autoDeployServices
                else
                    return @autoDeployServices
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def buildJobs(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.buildJobs
                else
                    return @buildJobs
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def buildOptions(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.buildOptions
                else
                    return @buildOptions
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def architecture(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.architecture
                else
                    return @architecture
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def vendor(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.vendor
                else
                    return @vendor
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def operatingSystem(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.operatingSystem
                else
                    return @operatingSystem
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def abi(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.abi
                else
                    return @abi
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def triplet(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.triplet
                else
                    return @triplet
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemName(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemName
                else
                    return @systemName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemFullName(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemFullName
                else
                    return @systemFullName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemId(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemId
                else
                    return @systemId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemRelease(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemRelease
                else
                    return @systemRelease
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemCodeName(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemCodeName
                else
                    return @systemCodeName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemDescription(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemDescription
                else
                    return @systemDescription
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVersion(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemVersion
                else
                    return @systemVersion
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVersionId(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemVersionId
                else
                    return @systemVersionId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemAnsiColor(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemAnsiColor
                else
                    return @systemAnsiColor
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemCpeName(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemCpeName
                else
                    return @systemCpeName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemHomeUrl(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemHomeUrl
                else
                    return @systemHomeUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemSupportUrl(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemSupportUrl
                else
                    return @systemSupportUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemBugReportUrl(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemBugReportUrl
                else
                    return @systemBugReportUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemPrivacyPolicyUrl(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemPrivacyPolicyUrl
                else
                    return @systemPrivacyPolicyUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemBuildId(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemBuildId
                else
                    return @systemBuildId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVariant(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemVariant
                else
                    return @systemVariant
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVariantId(forTarget = true) : String
                if forTarget && @targetPath != "/"
                    return targetConfiguration.systemVariantId
                else
                    return @systemVariantId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            #Target getter methods

            def targetDefaultMirror : String
                return targetConfiguration.defaultMirror
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetBuildKernelOptionsAsModule : Bool
                return targetConfiguration.buildKernelOptionsAsModule
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetAutoBuildKernel : Bool
                return targetConfiguration.autoBuildKernel
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetAutoDeployServices : Bool
                return targetConfiguration.autoDeployServices
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetBuildJobs : String
                return targetConfiguration.buildJobs
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetBuildOptions : String
                return targetConfiguration.buildOptions
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetArchitecture : String
                return targetConfiguration.architecture
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetVendor : String
                return targetConfiguration.vendor
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetOperatingSystem : String
                return targetConfiguration.operatingSystem
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetAbi : String
                return targetConfiguration.abi
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetTriplet : String
                return targetConfiguration.triplet
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemName : String
                return targetConfiguration.systemName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemFullName : String
                return targetConfiguration.systemFullName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemId : String
                return targetConfiguration.systemId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemRelease : String
                return targetConfiguration.systemRelease
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemCodeName : String
                return targetConfiguration.systemCodeName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemDescription : String
                return targetConfiguration.systemDescription
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemVersion : String
                return targetConfiguration.systemVersion
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemVersionId : String
                return targetConfiguration.systemVersionId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemAnsiColor : String
                return targetConfiguration.systemAnsiColor
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemCpeName : String
                return targetConfiguration.systemCpeName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemHomeUrl : String
                return targetConfiguration.systemHomeUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemSupportUrl : String
                return targetConfiguration.systemSupportUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemBugReportUrl : String
                return targetConfiguration.systemBugReportUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemPrivacyPolicyUrl : String
                return systemPrivacyPolicyUrl = targetConfiguration.systemPrivacyPolicyUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemBuildId : String
                return targetConfiguration.systemBuildId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemVariant : String
                return targetConfiguration.systemVariant
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def targetSystemVariantId : String
                return targetConfiguration.systemVariantId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            #Setter methods

            #   Generic
            # Selection records host settings only. Installation initializes its own directories.
            def forPlanning(root : String)
                copy = dup
                copy.planningPath = root
                copy
            rescue failure
                ISM::Error.propagate(failure)
            end

            protected def planningPath=(@targetPath : String)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def setTargetPath(@targetPath)
                writeHostConfiguration
            rescue failure
                ISM::Error.propagate(failure)
            end

            #   Host
            def setDefaultMirror(@defaultMirror)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            # Use the destination settings whenever a separate installation root is selected.
            def targetSettings : Settings
                if @targetPath == "/"
                    return self
                end

                if requested = Ism.requestedTargetSettings
                    return requested
                end

                return self.class.loadConfiguration(path: "#{@targetPath}#{Default::SettingsFilePath}", createMissing: false)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Validate both fields before changing the corresponding Settings.inf.
            def setSecurity(forTarget : Bool, policy : String? = nil, severity : String? = nil)
                if forTarget && @targetPath == "/"
                    raise ArgumentError.new(Default::ErrorTargetPathNotSetText)
                end

                target = forTarget ? targetSettings : self

                selectedPolicy = policy || target.securityPolicy
                selectedSeverity = severity || target.securitySeverity

                if policy == Core::Security::Assessment::Default::Disabled
                    raise ArgumentError.new(Controls::UsePolicy)
                end

                validateSecurity(policy: selectedPolicy, severity: selectedSeverity)

                if forTarget
                    writeTargetConfiguration(securityPolicy: selectedPolicy, securitySeverity: selectedSeverity)
                else
                    @securityPolicy = selectedPolicy
                    @securitySeverity = selectedSeverity
                    writeHostConfiguration
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def validateSecurity(policy : String, severity : String)
                if !Core::Security::Vulnerability::Default::Policies.includes?(policy) ||
                   !Core::Security::Vulnerability::Default::Levels.includes?(severity)
                    raise ArgumentError.new(Default::InvalidSecurity)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def setBuildKernelOptionsAsModule(@buildKernelOptionsAsModule)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setAutoBuildKernel(@autoBuildKernel)
                writeHostConfiguration

                rescue exception
                ISM::Error.report(exception)
            end

            def setAutoDeployServices(@autoDeployServices)
                writeHostConfiguration

                rescue exception
                ISM::Error.report(exception)
            end

            def setMemoryPerJob(value : String, target : Bool)
                selected = Core::Parallelism.memoryPerJobValue(value: value)

                if target
                    if @targetPath == "/"
                        raise ArgumentError.new(Default::ErrorTargetPathNotSetText)
                    end

                    if targetConfiguration.memoryPerJob != selected
                        writeTargetConfiguration(memoryPerJob: selected)
                    end
                elsif @memoryPerJob != selected
                    @memoryPerJob = selected

                    writeHostConfiguration
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def setParallelism(value : String, target : Bool)
                selected = Core::Parallelism.parallelismValue(value: value)

                if target
                    if @targetPath == "/"
                        raise ArgumentError.new(Default::ErrorTargetPathNotSetText)
                    end

                    if targetConfiguration.parallelism != selected
                        writeTargetConfiguration(parallelism: selected)
                    end
                elsif @parallelism != selected
                    @parallelism = selected

                    writeHostConfiguration
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def setBuildJobs(value : String)
                if Default::BuildJobsFilter.matches?(value)
                    if @buildJobs != value
                        @buildJobs = value
                        writeHostConfiguration
                    end
                else
                    Core::Notification.error(Default::ErrorInvalidValueText + value.inspect, nil, title: "Invalid build job count", action: Default::ErrorBuildJobsInvalidValueAdviceText)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setBuildOptions(@buildOptions)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setArchitecture(@architecture)
                setTriplet
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setVendor(@vendor)
                setTriplet
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setOperatingSystem(@operatingSystem)
                setTriplet
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setAbi(@abi)
                setTriplet
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTriplet
                @triplet = "#{@architecture}-#{@vendor}-#{@operatingSystem}-#{@abi}"

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemName(@systemName)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemFullName(@systemFullName)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemId(@systemId)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemRelease(@systemRelease)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemCodeName(@systemCodeName)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemDescription(@systemDescription)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVersion(@systemVersion)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVersionId(@systemVersionId)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemAnsiColor(@systemAnsiColor)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemCpeName(@systemCpeName)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemHomeUrl(@systemHomeUrl)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemSupportUrl(@systemSupportUrl)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemBugReportUrl(@systemBugReportUrl)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemPrivacyPolicyUrl(@systemPrivacyPolicyUrl)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemBuildId(@systemBuildId)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVariant(@systemVariant)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVariantId(@systemVariantId)
                writeHostConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            #   Target
            def setTargetDefaultMirror(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(defaultMirror: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetBuildKernelOptionsAsModule(value : Bool)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(buildKernelOptionsAsModule: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetAutoBuildKernel(value : Bool)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(autoBuildKernel: value)
                end

                rescue exception
                ISM::Error.report(exception)
            end

            def setTargetAutoDeployServices(value : Bool)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(autoDeployServices: value)
                end

                rescue exception
                ISM::Error.report(exception)
            end

            def setTargetBuildJobs(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    if Default::BuildJobsFilter.matches?(value)
                        if targetBuildJobs != value
                            writeTargetConfiguration(buildJobs: value)
                        end
                    else
                        Core::Notification.error(Default::ErrorInvalidValueText + value.inspect, nil, title: "Invalid build job count", action: Default::ErrorTargetBuildJobsInvalidValueAdviceText)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetBuildOptions(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(buildOptions: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetArchitecture(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    setTargetTriplet(architecture: value)
                    writeTargetConfiguration(architecture: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetVendor(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    setTargetTriplet(vendor: value)
                    writeTargetConfiguration(vendor: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetOperatingSystem(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    setTargetTriplet(operatingSystem: value)
                    writeTargetConfiguration(operatingSystem: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetAbi(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    setTargetTriplet(abi: value)
                    writeTargetConfiguration(abi: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetTriplet(architecture = targetConfiguration.architecture,
                                vendor = targetConfiguration.vendor,
                                operatingSystem = targetConfiguration.operatingSystem,
                                abi = targetConfiguration.abi)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(triplet: "#{architecture}-#{vendor}-#{operatingSystem}-#{abi}")
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemName(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end


            def setTargetSystemFullName(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemFullName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemId(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemRelease(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemRelease: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemCodeName(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemCodeName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemDescription(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemDescription: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemVersion(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemVersion: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemVersionId(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemVersionId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemAnsiColor(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemAnsiColor: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemCpeName(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemCpeName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemHomeUrl(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemHomeUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemSupportUrl(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemSupportUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemBugReportUrl(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemBugReportUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemPrivacyPolicyUrl(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemPrivacyPolicyUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemBuildId(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemBuildId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemVariant(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemVariant: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setTargetSystemVariantId(value : String)
                if Ism.hostSettings.targetPath == "/"
                    Core::Notification.error(Default::ErrorTargetPathNotSetText, nil, title: "Target settings unavailable", action: "Set the target path with ism settings settargetpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::TargetPathNotConfigured)
                else
                    writeTargetConfiguration(systemVariantId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

        end
    end
end
