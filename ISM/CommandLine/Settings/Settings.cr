module ISM
    class CommandLine
        class Settings

            include ISM::Core::Data::Exportable
            alias Controls = ISM::Core::Security::Policy::Default

            #Generic parameters
            getter    rootPath : String
            getter    defaultMirror : String
            getter    securityPolicy : String
            getter    securitySeverity : String
            property dependencyImages : String
            property dmVerity : String
            property vulnerabilityChecks : String
            property catalogueFreshness : String
            property individualSourceSignatures : String
            property securityProfile : String
            getter    buildKernelOptionsAsModule : Bool
            getter    autoBuildKernel : Bool
            getter    autoDeployServices : Bool
            getter    buildJobs : String
            getter    buildOptions : String

            #Host related parameters
            getter    systemTargetArchitecture : String
            getter    systemTargetVendor : String
            getter    systemTargetOs : String
            getter    systemTargetAbi : String
            getter    systemTarget : String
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
                            @rootPath = Default::RootPath,
                            @defaultMirror = Default::DefaultMirror,
                            @securityPolicy = Default::SecurityPolicy,
                            @securitySeverity = Default::SecuritySeverity,
                            @dependencyImages = Controls::Off,
                            @dmVerity = Controls::Off,
                            @vulnerabilityChecks = Controls::Auto,
                            @catalogueFreshness = Controls::Required,
                            @individualSourceSignatures = Controls::Off,
                            @securityProfile = String.new,
                            @buildKernelOptionsAsModule = Default::BuildKernelOptionsAsModule,
                            @autoBuildKernel = Default::AutoBuildKernel,
                            @autoDeployServices = Default::AutoDeployServices,
                            @buildJobs = Default::BuildJobs,
                            @buildOptions = Default::BuildOptions,

                            #Host related parameters
                            @systemTargetArchitecture = Default::SystemTargetArchitecture,
                            @systemTargetVendor = Default::SystemTargetVendor,
                            @systemTargetOs = Default::SystemTargetOs,
                            @systemTargetAbi = Default::SystemTargetAbi,
                            @systemTarget = Default::SystemTarget,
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

                if !Default::BuildJobsFilter.matches?(settings.buildJobs(relatedToChroot: false))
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
                                        rootPath : String,
                                        defaultMirror : String,
                                        securityPolicy : String,
                                        securitySeverity : String,
                                        dependencyImages : String,
                                        dmVerity : String,
                                        vulnerabilityChecks : String,
                                        catalogueFreshness : String,
                                        individualSourceSignatures : String,
                                        securityProfile : String,
                                        buildKernelOptionsAsModule : Bool,
                                        autoBuildKernel : Bool,
                                        autoDeployServices : Bool,
                                        buildJobs : String,
                                        buildOptions : String,

                                        #Host related parameters
                                        systemTargetArchitecture : String,
                                        systemTargetVendor : String,
                                        systemTargetOs : String,
                                        systemTargetAbi : String,
                                        systemTarget : String,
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
                            rootPath: rootPath,
                            defaultMirror: defaultMirror,
                            securityPolicy: securityPolicy,
                            securitySeverity: securitySeverity,
                            dependencyImages: dependencyImages,
                            dmVerity: dmVerity,
                            vulnerabilityChecks: vulnerabilityChecks,
                            catalogueFreshness: catalogueFreshness,
                            individualSourceSignatures: individualSourceSignatures,
                            securityProfile: securityProfile,
                            buildKernelOptionsAsModule: buildKernelOptionsAsModule,
                            autoBuildKernel: autoBuildKernel,
                            autoDeployServices: autoDeployServices,
                            buildJobs: buildJobs,
                            buildOptions: buildOptions,

                            #Host related parameters
                            systemTargetArchitecture: systemTargetArchitecture,
                            systemTargetVendor: systemTargetVendor,
                            systemTargetOs: systemTargetOs,
                            systemTargetAbi: systemTargetAbi,
                            systemTarget: systemTarget,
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


                if path != filePath && Ism.requestedConfiguration
                    Ism.requestedConfiguration = settings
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
                writeSystemConfiguration
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def writeSystemConfiguration
                self.class.writeConfiguration(  #File path
                                                self.class.filePath,

                                                #Generic parameters
                                                @rootPath,
                                                @defaultMirror,
                                                @securityPolicy,
                                                @securitySeverity,
                                                @dependencyImages,
                                                @dmVerity,
                                                @vulnerabilityChecks,
                                                @catalogueFreshness,
                                                @individualSourceSignatures,
                                                @securityProfile,
                                                @buildKernelOptionsAsModule,
                                                @autoBuildKernel,
                                                @autoDeployServices,
                                                @buildJobs,
                                                @buildOptions,

                                                #Host related parameters
                                                @systemTargetArchitecture,
                                                @systemTargetVendor,
                                                @systemTargetOs,
                                                @systemTargetAbi,
                                                @systemTarget,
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
                                      message: ISM::Error::Default::WriteSystemConfigurationFileFailure % self.class.filePath)
            end

            private def writeChrootConfiguration(   defaultMirror = chrootConfiguration.defaultMirror,
                                            securityPolicy = chrootConfiguration.securityPolicy,
                                            securitySeverity = chrootConfiguration.securitySeverity,
                                            dependencyImages = chrootConfiguration.dependencyImages,
                                            dmVerity = chrootConfiguration.dmVerity,
                                            vulnerabilityChecks = chrootConfiguration.vulnerabilityChecks,
                                            catalogueFreshness = chrootConfiguration.catalogueFreshness,
                                            individualSourceSignatures = chrootConfiguration.individualSourceSignatures,
                                            securityProfile = chrootConfiguration.securityProfile,
                                            buildKernelOptionsAsModule = chrootConfiguration.buildKernelOptionsAsModule,
                                            autoBuildKernel = chrootConfiguration.autoBuildKernel,
                                            autoDeployServices = chrootConfiguration.autoDeployServices,
                                            buildJobs = chrootConfiguration.buildJobs,
                                            buildOptions = chrootConfiguration.buildOptions,
                                            systemTargetArchitecture = chrootConfiguration.systemTargetArchitecture,
                                            systemTargetVendor = chrootConfiguration.systemTargetVendor,
                                            systemTargetOs = chrootConfiguration.systemTargetOs,
                                            systemTargetAbi = chrootConfiguration.systemTargetAbi,
                                            systemTarget = chrootConfiguration.systemTarget,
                                            systemName = chrootConfiguration.systemName,
                                            systemFullName = chrootConfiguration.systemFullName,
                                            systemId = chrootConfiguration.systemId,
                                            systemRelease = chrootConfiguration.systemRelease,
                                            systemCodeName = chrootConfiguration.systemCodeName,
                                            systemDescription = chrootConfiguration.systemDescription,
                                            systemVersion = chrootConfiguration.systemVersion,
                                            systemVersionId = chrootConfiguration.systemVersionId,
                                            systemAnsiColor = chrootConfiguration.systemAnsiColor,
                                            systemCpeName = chrootConfiguration.systemCpeName,
                                            systemHomeUrl = chrootConfiguration.systemHomeUrl,
                                            systemSupportUrl = chrootConfiguration.systemSupportUrl,
                                            systemBugReportUrl = chrootConfiguration.systemBugReportUrl,
                                            systemPrivacyPolicyUrl = chrootConfiguration.systemPrivacyPolicyUrl,
                                            systemBuildId = chrootConfiguration.systemBuildId,
                                            systemVariant = chrootConfiguration.systemVariant,
                                            systemVariantId = chrootConfiguration.systemVariantId)
                self.class.writeConfiguration(  #File path
                                                "#{@rootPath}#{Default::SettingsFilePath}",
                                                #Generic parameters
                                                Default::RootPath,
                                                defaultMirror,
                                                securityPolicy,
                                                securitySeverity,
                                                dependencyImages,
                                                dmVerity,
                                                vulnerabilityChecks,
                                                catalogueFreshness,
                                                individualSourceSignatures,
                                                securityProfile,
                                                buildKernelOptionsAsModule,
                                                autoBuildKernel,
                                                autoDeployServices,
                                                buildJobs,
                                                buildOptions,
                                                systemTargetArchitecture,
                                                systemTargetVendor,
                                                systemTargetOs,
                                                systemTargetAbi,
                                                systemTarget,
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
                                      message: ISM::Error::Default::WriteChrootConfigurationFileFailure % "#{@rootPath}#{Default::SettingsFilePath}")
            end

            #Generic methods
            def temporaryPath
                return "#{@rootPath}#{Path::TemporaryDirectory}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesPath
                return "#{@rootPath}#{Path::SourcesDirectory}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def toolsPath
                return "#{@rootPath}#{Path::ToolsDirectory}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def chrootConfiguration
                if requested = Ism.requestedConfiguration
                    return requested
                end

                path = "#{@rootPath}#{Default::SettingsFilePath}"

                return self.class.loadConfiguration(path)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            #Host/Chroot methods (Used by software installer API)

            def defaultMirror(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.defaultMirror
                else
                    return @defaultMirror
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def buildKernelOptionsAsModule(relatedToChroot = true) : Bool
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.buildKernelOptionsAsModule
                else
                    return @buildKernelOptionsAsModule
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def autoBuildKernel(relatedToChroot = true) : Bool
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.autoBuildKernel
                else
                    return @autoBuildKernel
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def autoDeployServices(relatedToChroot = true) : Bool
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.autoDeployServices
                else
                    return @autoDeployServices
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def buildJobs(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.buildJobs
                else
                    return @buildJobs
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def buildOptions(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.buildOptions
                else
                    return @buildOptions
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemTargetArchitecture(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetArchitecture
                else
                    return @systemTargetArchitecture
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemTargetVendor(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetVendor
                else
                    return @systemTargetVendor
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemTargetOs(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetOs
                else
                    return @systemTargetOs
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemTargetAbi(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetAbi
                else
                    return @systemTargetAbi
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemTarget(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTarget
                else
                    return @systemTarget
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemName
                else
                    return @systemName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemFullName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemFullName
                else
                    return @systemFullName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemId
                else
                    return @systemId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemRelease(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemRelease
                else
                    return @systemRelease
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemCodeName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemCodeName
                else
                    return @systemCodeName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemDescription(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemDescription
                else
                    return @systemDescription
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVersion(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVersion
                else
                    return @systemVersion
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVersionId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVersionId
                else
                    return @systemVersionId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemAnsiColor(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemAnsiColor
                else
                    return @systemAnsiColor
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemCpeName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemCpeName
                else
                    return @systemCpeName
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemHomeUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemHomeUrl
                else
                    return @systemHomeUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemSupportUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemSupportUrl
                else
                    return @systemSupportUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemBugReportUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemBugReportUrl
                else
                    return @systemBugReportUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemPrivacyPolicyUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemPrivacyPolicyUrl
                else
                    return @systemPrivacyPolicyUrl
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemBuildId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemBuildId
                else
                    return @systemBuildId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVariant(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVariant
                else
                    return @systemVariant
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def systemVariantId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVariantId
                else
                    return @systemVariantId
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            #Chroot getter methods

            def chrootDefaultMirror : String
                return chrootConfiguration.defaultMirror
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootBuildKernelOptionsAsModule : Bool
                return chrootConfiguration.buildKernelOptionsAsModule
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootAutoBuildKernel : Bool
                return chrootConfiguration.autoBuildKernel
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootAutoDeployServices : Bool
                return chrootConfiguration.autoDeployServices
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootBuildJobs : String
                return chrootConfiguration.buildJobs
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootBuildOptions : String
                return chrootConfiguration.buildOptions
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemTargetArchitecture : String
                return chrootConfiguration.systemTargetArchitecture
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemTargetVendor : String
                return chrootConfiguration.systemTargetVendor
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemTargetOs : String
                return chrootConfiguration.systemTargetOs
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemTargetAbi : String
                return chrootConfiguration.systemTargetAbi
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemTarget : String
                return chrootConfiguration.systemTarget
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemName : String
                return chrootConfiguration.systemName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemFullName : String
                return chrootConfiguration.systemFullName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemId : String
                return chrootConfiguration.systemId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemRelease : String
                return chrootConfiguration.systemRelease
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemCodeName : String
                return chrootConfiguration.systemCodeName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemDescription : String
                return chrootConfiguration.systemDescription
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemVersion : String
                return chrootConfiguration.systemVersion
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemVersionId : String
                return chrootConfiguration.systemVersionId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemAnsiColor : String
                return chrootConfiguration.systemAnsiColor
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemCpeName : String
                return chrootConfiguration.systemCpeName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemHomeUrl : String
                return chrootConfiguration.systemHomeUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemSupportUrl : String
                return chrootConfiguration.systemSupportUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemBugReportUrl : String
                return chrootConfiguration.systemBugReportUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemPrivacyPolicyUrl : String
                return systemPrivacyPolicyUrl = chrootConfiguration.systemPrivacyPolicyUrl
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemBuildId : String
                return chrootConfiguration.systemBuildId
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemVariant : String
                return chrootConfiguration.systemVariant
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def chrootSystemVariantId : String
                return chrootConfiguration.systemVariantId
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

            protected def planningPath=(@rootPath : String)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def setRootPath(@rootPath)
                writeSystemConfiguration
            rescue failure
                ISM::Error.propagate(failure)
            end

            #   Host
            def setDefaultMirror(@defaultMirror)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            # Use the destination settings whenever a separate installation root is selected.
            def targetSecuritySettings : Settings
                if @rootPath == "/"
                    return self
                end

                if requested = Ism.requestedConfiguration
                    return requested
                end

                return self.class.loadConfiguration(path: "#{@rootPath}#{Default::SettingsFilePath}", createMissing: false)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Validate both fields before changing the corresponding Settings.inf.
            def setSecurity(chroot : Bool, policy : String? = nil, severity : String? = nil)
                if chroot && @rootPath == "/"
                    raise ArgumentError.new(Default::ErrorChrootPathNotSetText)
                end

                target = chroot ? targetSecuritySettings : self

                selectedPolicy = policy || target.securityPolicy
                selectedSeverity = severity || target.securitySeverity

                if policy == Core::Security::Assessment::Default::Disabled
                    raise ArgumentError.new(Controls::UsePolicy)
                end

                validateSecurity(policy: selectedPolicy, severity: selectedSeverity)

                if chroot
                    writeChrootConfiguration(securityPolicy: selectedPolicy, securitySeverity: selectedSeverity)
                else
                    @securityPolicy = selectedPolicy
                    @securitySeverity = selectedSeverity
                    writeSystemConfiguration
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
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setAutoBuildKernel(@autoBuildKernel)
                writeSystemConfiguration

                rescue exception
                ISM::Error.report(exception)
            end

            def setAutoDeployServices(@autoDeployServices)
                writeSystemConfiguration

                rescue exception
                ISM::Error.report(exception)
            end

            def setBuildJobs(value : String)
                if Default::BuildJobsFilter.matches?(value)
                    if @buildJobs != value
                        @buildJobs = value
                        writeSystemConfiguration
                    end
                else
                    Core::Notification.error(Default::ErrorInvalidValueText + value.inspect, nil, title: "Invalid build job count", action: Default::ErrorBuildJobsInvalidValueAdviceText)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setBuildOptions(@buildOptions)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemTargetArchitecture(@systemTargetArchitecture)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemTargetVendor(@systemTargetVendor)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemTargetOs(@systemTargetOs)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemTargetAbi(@systemTargetAbi)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemTarget
                @systemTarget = "#{@systemTargetArchitecture}-#{@systemTargetVendor}-#{@systemTargetOs}-#{@systemTargetAbi}"

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemName(@systemName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemFullName(@systemFullName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemId(@systemId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemRelease(@systemRelease)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemCodeName(@systemCodeName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemDescription(@systemDescription)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVersion(@systemVersion)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVersionId(@systemVersionId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemAnsiColor(@systemAnsiColor)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemCpeName(@systemCpeName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemHomeUrl(@systemHomeUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemSupportUrl(@systemSupportUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemBugReportUrl(@systemBugReportUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemPrivacyPolicyUrl(@systemPrivacyPolicyUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemBuildId(@systemBuildId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVariant(@systemVariant)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def setSystemVariantId(@systemVariantId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            #   Chroot
            def setChrootDefaultMirror(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(defaultMirror: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootBuildKernelOptionsAsModule(value : Bool)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(buildKernelOptionsAsModule: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootAutoBuildKernel(value : Bool)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(autoBuildKernel: value)
                end

                rescue exception
                ISM::Error.report(exception)
            end

            def setChrootAutoDeployServices(value : Bool)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(autoDeployServices: value)
                end

                rescue exception
                ISM::Error.report(exception)
            end

            def setChrootBuildJobs(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    if Default::BuildJobsFilter.matches?(value)
                        if chrootBuildJobs != value
                            writeChrootConfiguration(buildJobs: value)
                        end
                    else
                        Core::Notification.error(Default::ErrorInvalidValueText + value.inspect, nil, title: "Invalid build job count", action: Default::ErrorChrootBuildJobsInvalidValueAdviceText)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootBuildOptions(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(buildOptions: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemTargetArchitecture(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    setChrootSystemTarget(architecture: value)
                    writeChrootConfiguration(systemTargetArchitecture: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemTargetVendor(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    setChrootSystemTarget(vendor: value)
                    writeChrootConfiguration(systemTargetVendor: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemTargetOs(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    setChrootSystemTarget(os: value)
                    writeChrootConfiguration(systemTargetOs: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemTargetAbi(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    setChrootSystemTarget(abi: value)
                    writeChrootConfiguration(systemTargetAbi: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemTarget(architecture = chrootConfiguration.systemTargetArchitecture,
                                vendor = chrootConfiguration.systemTargetVendor,
                                os = chrootConfiguration.systemTargetOs,
                                abi = chrootConfiguration.systemTargetAbi)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemTarget: "#{architecture}-#{vendor}-#{os}-#{abi}")
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end


            def setChrootSystemFullName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemFullName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemRelease(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemRelease: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemCodeName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemCodeName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemDescription(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemDescription: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemVersion(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVersion: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemVersionId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVersionId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemAnsiColor(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemAnsiColor: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemCpeName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemCpeName: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemHomeUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemHomeUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemSupportUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemSupportUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemBugReportUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemBugReportUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemPrivacyPolicyUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemPrivacyPolicyUrl: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemBuildId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemBuildId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemVariant(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVariant: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

            def setChrootSystemVariantId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVariantId: value)
                end

                rescue exception
                    ISM::Error.report(exception)
            end

        end
    end
end
