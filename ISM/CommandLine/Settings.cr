module ISM

    class CommandLine

        class Settings

            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"

                ErrorInvalidValueText = "Invalid value detected: "
                ErrorMakeOptionsInvalidValueAdviceText = "Use -jX, where X is the number of jobs to run in parallel."
                ErrorChrootMakeOptionsInvalidValueAdviceText = "Use -jX, where X is the number of jobs to run in parallel."
                ErrorChrootPathNotSetText = "The root path for the new system is not set. Please set it first."

                #Class related
                MakeOptionsFilter = /-j[0-9]/
                SettingsFilePath = "#{Path::SettingsDirectory}#{Filename::Settings}"

                #Generic parameters
                RootPath = "/"
                DefaultMirror = "Uk"
                SecurityPolicy = "interactive"
                SecuritySeverity = "low"
                InvalidSecurity = "Invalid security policy or severity."
                BuildKernelOptionsAsModule = true
                AutoBuildKernel = true
                KernelConfigTargets = { :initial => "defconfig",
                                        :normalize => "olddefconfig"}
                AutoDeployServices = true
                MakeOptions = "-j1"
                BuildOptions = "-march=native -O2 -pipe"

                #Host related parameters
                SystemTargetArchitecture = "x86_64"
                SystemTargetVendor = "unknown"
                SystemTargetOs = "linux"
                SystemTargetAbi = "gnu"
                SystemTarget = "#{SystemTargetArchitecture}-#{SystemTargetVendor}-#{SystemTargetOs}-#{SystemTargetAbi}"
                SystemName = "Unknown"
                SystemFullName ="Unknown Linux System"
                SystemId = "?"
                SystemRelease = "?"
                SystemCodeName = "?"
                SystemDescription = "None"
                SystemVersion = "?"
                SystemVersionId = "?"
                SystemAnsiColor = "?"
                SystemCpeName = "Unknown"
                SystemHomeUrl = "None"
                SystemSupportUrl = "None"
                SystemBugReportUrl = "None"
                SystemPrivacyPolicyUrl = "None"
                SystemBuildId = "?"
                SystemVariant = "None"
                SystemVariantId = "None"

            end

            include ISM::Core::Data::Exportable

            #Generic parameters
            getter    rootPath : String
            getter    defaultMirror : String
            getter    securityPolicy : String
            getter    securitySeverity : String
            getter    buildKernelOptionsAsModule : Bool
            getter    autoBuildKernel : Bool
            getter    autoDeployServices : Bool
            getter    makeOptions : String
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
            end

            def writeData(io : IO, depth : Int32 = 0)
                native = String.build { |buffer| super(buffer, 0) }
                Core::FieldInf.new(native, self.class.name).writeSettings(io)
            end

            def initialize( #Generic parameters
                            @rootPath = Default::RootPath,
                            @defaultMirror = Default::DefaultMirror,
                            @securityPolicy = Default::SecurityPolicy,
                            @securitySeverity = Default::SecuritySeverity,
                            @buildKernelOptionsAsModule = Default::BuildKernelOptionsAsModule,
                            @autoBuildKernel = Default::AutoBuildKernel,
                            @autoDeployServices = Default::AutoDeployServices,
                            @makeOptions = Default::MakeOptions,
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
            end

            def self.generateConfiguration(path = filePath)
                finalPath = path.chomp(path[path.rindex("/")..-1])

                if !Dir.exists?(finalPath)
                    Dir.mkdir_p(finalPath)
                end

                Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "generateConfiguration",
                                    errorTitle: "Execution failure",
                                    error: (ISM::CommandLine::Settings::Default::FailedToGenerateTheConfigurationFileAtText % {path}),
                                    exception: exception)
            end

            def self.loadConfiguration(path = filePath, createMissing : Bool = !Ism.readOnly)
                if !File.exists?(path)
                    if !createMissing
                        return new
                    end

                    generateConfiguration(path)
                end

                return readData(path)

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "loadConfiguration",
                                    errorTitle: "Execution failure",
                                    error: "Failed to load configuration file from #{path}",
                                    exception: exception)
            end

            def self.writeConfiguration(#File path
                                        path : String,

                                        #Generic parameters
                                        rootPath : String,
                                        defaultMirror : String,
                                        securityPolicy : String,
                                        securitySeverity : String,
                                        buildKernelOptionsAsModule : Bool,
                                        autoBuildKernel : Bool,
                                        autoDeployServices : Bool,
                                        makeOptions : String,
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

                finalPath = path.chomp(path[path.rindex("/")..-1])

                if !Dir.exists?(finalPath)
                    Dir.mkdir_p(finalPath)
                end

                settings = self.new(#Generic parameters
                            rootPath: rootPath,
                            defaultMirror: defaultMirror,
                            securityPolicy: securityPolicy,
                            securitySeverity: securitySeverity,
                            buildKernelOptionsAsModule: buildKernelOptionsAsModule,
                            autoBuildKernel: autoBuildKernel,
                            autoDeployServices: autoDeployServices,
                            makeOptions: makeOptions,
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


                Core::OperationGuard.publishConfiguration(path: path, configuration: settings)

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "writeConfiguration",
                                    errorTitle: "Execution failure",
                                    error: "Failed to write configuration file to #{path}",
                                    exception: exception)
            end

            private def writeSystemConfiguration
                self.class.writeConfiguration(  #File path
                                                self.class.filePath,

                                                #Generic parameters
                                                @rootPath,
                                                @defaultMirror,
                                                @securityPolicy,
                                                @securitySeverity,
                                                @buildKernelOptionsAsModule,
                                                @autoBuildKernel,
                                                @autoDeployServices,
                                                @makeOptions,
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "writeSystemConfiguration",
                                    errorTitle: "Execution failure",
                                    error: "Failed to write system configuration file to #{self.class.filePath}",
                                    exception: exception)
            end

            private def writeChrootConfiguration(   defaultMirror = chrootConfiguration.defaultMirror,
                                            securityPolicy = chrootConfiguration.securityPolicy,
                                            securitySeverity = chrootConfiguration.securitySeverity,
                                            buildKernelOptionsAsModule = chrootConfiguration.buildKernelOptionsAsModule,
                                            autoBuildKernel = chrootConfiguration.autoBuildKernel,
                                            autoDeployServices = chrootConfiguration.autoDeployServices,
                                            makeOptions = chrootConfiguration.makeOptions,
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
                                                buildKernelOptionsAsModule,
                                                autoBuildKernel,
                                                autoDeployServices,
                                                makeOptions,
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "writeChrootConfiguration",
                                    errorTitle: "Execution failure",
                                    error: "Failed to write chroot configuration file to #{"#{@rootPath}#{Default::SettingsFilePath}"}",
                                    exception: exception)
            end

            #Generic methods
            def temporaryPath
                return "#{@rootPath}#{Path::TemporaryDirectory}"
            end

            def sourcesPath
                return "#{@rootPath}#{Path::SourcesDirectory}"
            end

            def toolsPath
                return "#{@rootPath}#{Path::ToolsDirectory}"
            end

            private def chrootConfiguration
                path = "#{@rootPath}#{Default::SettingsFilePath}"

                return self.class.loadConfiguration(path)
            end

            #Host/Chroot methods (Used by software installer API)

            def defaultMirror(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.defaultMirror
                else
                    return @defaultMirror
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "defaultMirror",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def buildKernelOptionsAsModule(relatedToChroot = true) : Bool
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.buildKernelOptionsAsModule
                else
                    return @buildKernelOptionsAsModule
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "buildKernelOptionsAsModule",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def autoBuildKernel(relatedToChroot = true) : Bool
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.autoBuildKernel
                else
                    return @autoBuildKernel
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "autoBuildKernel",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def autoDeployServices(relatedToChroot = true) : Bool
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.autoDeployServices
                else
                    return @autoDeployServices
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "autoDeployServices",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def makeOptions(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.makeOptions
                else
                    return @makeOptions
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "makeOptions",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def buildOptions(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.buildOptions
                else
                    return @buildOptions
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "buildOptions",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemTargetArchitecture(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetArchitecture
                else
                    return @systemTargetArchitecture
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemTargetArchitecture",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemTargetVendor(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetVendor
                else
                    return @systemTargetVendor
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemTargetVendor",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemTargetOs(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetOs
                else
                    return @systemTargetOs
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemTargetOs",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemTargetAbi(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTargetAbi
                else
                    return @systemTargetAbi
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemTargetAbi",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemTarget(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemTarget
                else
                    return @systemTarget
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemTarget",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemName
                else
                    return @systemName
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemFullName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemFullName
                else
                    return @systemFullName
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemFullName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemId
                else
                    return @systemId
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemRelease(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemRelease
                else
                    return @systemRelease
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemRelease",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemCodeName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemCodeName
                else
                    return @systemCodeName
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemCodeName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemDescription(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemDescription
                else
                    return @systemDescription
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemDescription",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemVersion(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVersion
                else
                    return @systemVersion
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemVersion",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemVersionId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVersionId
                else
                    return @systemVersionId
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemVersionId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemAnsiColor(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemAnsiColor
                else
                    return @systemAnsiColor
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemAnsiColor",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemCpeName(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemCpeName
                else
                    return @systemCpeName
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemCpeName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemHomeUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemHomeUrl
                else
                    return @systemHomeUrl
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemHomeUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemSupportUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemSupportUrl
                else
                    return @systemSupportUrl
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemSupportUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemBugReportUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemBugReportUrl
                else
                    return @systemBugReportUrl
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemBugReportUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemPrivacyPolicyUrl(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemPrivacyPolicyUrl
                else
                    return @systemPrivacyPolicyUrl
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemPrivacyPolicyUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemBuildId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemBuildId
                else
                    return @systemBuildId
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemBuildId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemVariant(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVariant
                else
                    return @systemVariant
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemVariant",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def systemVariantId(relatedToChroot = true) : String
                if relatedToChroot && @rootPath != "/"
                    return chrootConfiguration.systemVariantId
                else
                    return @systemVariantId
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "systemVariantId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            #Chroot getter methods

            def chrootDefaultMirror : String
                return chrootConfiguration.defaultMirror
            end

            def chrootBuildKernelOptionsAsModule : Bool
                return chrootConfiguration.buildKernelOptionsAsModule
            end

            def chrootAutoBuildKernel : Bool
                return chrootConfiguration.autoBuildKernel
            end

            def chrootAutoDeployServices : Bool
                return chrootConfiguration.autoDeployServices
            end

            def chrootMakeOptions : String
                return chrootConfiguration.makeOptions
            end

            def chrootBuildOptions : String
                return chrootConfiguration.buildOptions
            end

            def chrootSystemTargetArchitecture : String
                return chrootConfiguration.systemTargetArchitecture
            end

            def chrootSystemTargetVendor : String
                return chrootConfiguration.systemTargetVendor
            end

            def chrootSystemTargetOs : String
                return chrootConfiguration.systemTargetOs
            end

            def chrootSystemTargetAbi : String
                return chrootConfiguration.systemTargetAbi
            end

            def chrootSystemTarget : String
                return chrootConfiguration.systemTarget
            end

            def chrootSystemName : String
                return chrootConfiguration.systemName
            end

            def chrootSystemFullName : String
                return chrootConfiguration.systemFullName
            end

            def chrootSystemId : String
                return chrootConfiguration.systemId
            end

            def chrootSystemRelease : String
                return chrootConfiguration.systemRelease
            end

            def chrootSystemCodeName : String
                return chrootConfiguration.systemCodeName
            end

            def chrootSystemDescription : String
                return chrootConfiguration.systemDescription
            end

            def chrootSystemVersion : String
                return chrootConfiguration.systemVersion
            end

            def chrootSystemVersionId : String
                return chrootConfiguration.systemVersionId
            end

            def chrootSystemAnsiColor : String
                return chrootConfiguration.systemAnsiColor
            end

            def chrootSystemCpeName : String
                return chrootConfiguration.systemCpeName
            end

            def chrootSystemHomeUrl : String
                return chrootConfiguration.systemHomeUrl
            end

            def chrootSystemSupportUrl : String
                return chrootConfiguration.systemSupportUrl
            end

            def chrootSystemBugReportUrl : String
                return chrootConfiguration.systemBugReportUrl
            end

            def chrootSystemPrivacyPolicyUrl : String
                return systemPrivacyPolicyUrl = chrootConfiguration.systemPrivacyPolicyUrl
            end

            def chrootSystemBuildId : String
                return chrootConfiguration.systemBuildId
            end

            def chrootSystemVariant : String
                return chrootConfiguration.systemVariant
            end

            def chrootSystemVariantId : String
                return chrootConfiguration.systemVariantId
            end

            #Setter methods

            #   Generic
            def setRootPath(@rootPath)
                writeSystemConfiguration

                Ism.loadBaseDirectories

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setRootPath",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            #   Host
            def setDefaultMirror(@defaultMirror)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setDefaultMirror",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            # Use the destination settings whenever a separate installation root is selected.
            def targetSecuritySettings : Settings
                if @rootPath == "/"
                    return self
                end

                return self.class.loadConfiguration(path: "#{@rootPath}#{Default::SettingsFilePath}", createMissing: false)
            end

            # Validate both fields before changing the corresponding Settings.inf.
            def setSecurity(chroot : Bool, policy : String? = nil, severity : String? = nil)
                if chroot && @rootPath == "/"
                    raise ArgumentError.new(Default::ErrorChrootPathNotSetText)
                end

                target = chroot ? targetSecuritySettings : self
                selectedPolicy = policy || target.securityPolicy
                selectedSeverity = severity || target.securitySeverity
                validateSecurity(policy: selectedPolicy, severity: selectedSeverity)

                if chroot
                    writeChrootConfiguration(securityPolicy: selectedPolicy, securitySeverity: selectedSeverity)
                else
                    @securityPolicy = selectedPolicy
                    @securitySeverity = selectedSeverity
                    writeSystemConfiguration
                end
            end

            def validateSecurity(policy : String, severity : String)
                if !Core::Security::Vulnerability::Default::Policies.includes?(policy) ||
                   !Core::Security::Vulnerability::Default::Levels.includes?(severity)
                    raise ArgumentError.new(Default::InvalidSecurity)
                end
            end

            def setBuildKernelOptionsAsModule(@buildKernelOptionsAsModule)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setBuildKernelOptionsAsModule",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setAutoBuildKernel(@autoBuildKernel)
                writeSystemConfiguration

                rescue exception
                ISM::Error.show(className: "ISM::CommandLine::Settings",
                                functionName: "setAutoBuildKernel",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            end

            def setAutoDeployServices(@autoDeployServices)
                writeSystemConfiguration

                rescue exception
                ISM::Error.show(className: "ISM::CommandLine::Settings",
                                functionName: "setAutoDeployServices",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            end

            def setMakeOptions(value : String)
                if Default::MakeOptionsFilter.matches?(value)
                    @makeOptions = value
                    writeSystemConfiguration
                else
                    Core::Notification.error(Default::ErrorInvalidValueText + value.inspect, nil, title: "Invalid make options", action: Default::ErrorMakeOptionsInvalidValueAdviceText)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setMakeOptions",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setBuildOptions(@buildOptions)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setBuildOptions",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemTargetArchitecture(@systemTargetArchitecture)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemTargetArchitecture",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemTargetVendor(@systemTargetVendor)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemTargetVendor",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemTargetOs(@systemTargetOs)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemTargetOs",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemTargetAbi(@systemTargetAbi)
                setSystemTarget
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemTargetAbi",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemTarget
                @systemTarget = "#{@systemTargetArchitecture}-#{@systemTargetVendor}-#{@systemTargetOs}-#{@systemTargetAbi}"

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemTarget",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemName(@systemName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemFullName(@systemFullName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemFullName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemId(@systemId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemRelease(@systemRelease)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemRelease",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemCodeName(@systemCodeName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemCodeName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemDescription(@systemDescription)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemDescription",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemVersion(@systemVersion)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemVersion",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemVersionId(@systemVersionId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemVersionId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemAnsiColor(@systemAnsiColor)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemAnsiColor",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemCpeName(@systemCpeName)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemCpeName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemHomeUrl(@systemHomeUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemHomeUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemSupportUrl(@systemSupportUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemSupportUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemBugReportUrl(@systemBugReportUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemBugReportUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemPrivacyPolicyUrl(@systemPrivacyPolicyUrl)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemPrivacyPolicyUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemBuildId(@systemBuildId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemBuildId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemVariant(@systemVariant)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemVariant",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setSystemVariantId(@systemVariantId)
                writeSystemConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setSystemVariantId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootDefaultMirror",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootBuildKernelOptionsAsModule(value : Bool)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(buildKernelOptionsAsModule: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootBuildKernelOptionsAsModule",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootAutoBuildKernel(value : Bool)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(autoBuildKernel: value)
                end

                rescue exception
                ISM::Error.show(className: "ISM::CommandLine::Settings",
                                functionName: "setChrootAutoBuildKernel",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            end

            def setChrootAutoDeployServices(value : Bool)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(autoDeployServices: value)
                end

                rescue exception
                ISM::Error.show(className: "ISM::CommandLine::Settings",
                                functionName: "setChrootAutoDeployServices",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            end

            def setChrootMakeOptions(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    if Default::MakeOptionsFilter.matches?(value)
                        writeChrootConfiguration(makeOptions: value)
                    else
                        Core::Notification.error(Default::ErrorInvalidValueText + value.inspect, nil, title: "Invalid make options", action: Default::ErrorChrootMakeOptionsInvalidValueAdviceText)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidSetting)
                    end
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootMakeOptions",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootBuildOptions(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(buildOptions: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootBuildOptions",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemTargetArchitecture",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemTargetVendor",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemTargetOs",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemTargetAbi",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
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
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemTarget",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemName: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end


            def setChrootSystemFullName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemFullName: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemFullName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemId: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemRelease(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemRelease: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemRelease",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemCodeName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemCodeName: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemCodeName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemDescription(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemDescription: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemDescription",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemVersion(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVersion: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemVersion",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemVersionId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVersionId: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemVersionId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemAnsiColor(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemAnsiColor: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemAnsiColor",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemCpeName(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemCpeName: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemCpeName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemHomeUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemHomeUrl: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemHomeUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemSupportUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemSupportUrl: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemSupportUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemBugReportUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemBugReportUrl: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemBugReportUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemPrivacyPolicyUrl(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemPrivacyPolicyUrl: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemPrivacyPolicyUrl",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemBuildId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemBuildId: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemBuildId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemVariant(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVariant: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemVariant",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setChrootSystemVariantId(value : String)
                if Ism.settings.rootPath == "/"
                    Core::Notification.error(Default::ErrorChrootPathNotSetText, nil, title: "Chroot settings unavailable", action: "Set the target path with ism settings setrootpath.")
                    Ism.exitProgram(code: ISM::Core::ExitCode::ChrootPathNotConfigured)
                else
                    writeChrootConfiguration(systemVariantId: value)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Settings",
                                    functionName: "setChrootSystemVariantId",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

        end

    end

end
