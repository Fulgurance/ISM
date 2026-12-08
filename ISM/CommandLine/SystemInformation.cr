module ISM

    class CommandLine

        class SystemInformation

            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"
                FailedToWriteTheConfigurationFileToText = "Failed to write the configuration file to %s"

                SystemInformationFilePath = "#{Path::SettingsDirectory}#{Filename::SystemInformation}"

            end

            include JSON::Serializable

            property crossToolchainFullyBuilt : Bool
            property handleChroot : Bool

            def initialize( @crossToolchainFullyBuilt = false,
                            @handleChroot = false)
            end

            def self.filePath : String
                return Ism.settings.rootPath+Default::SystemInformationFilePath
            end

            def self.generateConfiguration(path = filePath)
                finalPath = path.chomp(path[path.rindex("/")..-1])

                if !Dir.exists?(finalPath)
                    Dir.mkdir_p(finalPath)
                end

                Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::SystemInformation",
                                    functionName: "generateConfiguration",
                                    errorTitle: "Execution failure",
                                    error: (ISM::CommandLine::SystemInformation::Default::FailedToGenerateTheConfigurationFileAtText % {path}),
                                    exception: exception)
            end

            def self.loadConfiguration(path = filePath, createMissing : Bool = true)
                if !File.exists?(path)
                    if !createMissing
                        return new
                    end

                    generateConfiguration(path)
                end

                return from_json(File.read(path))

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::SystemInformation",
                                    functionName: "loadConfiguration",
                                    errorTitle: "Execution failure",
                                    error: "Failed to load configuration file from #{path}",
                                    exception: exception)
            end

            def writeConfiguration(path = self.class.filePath)
                Core::OperationGuard.publishConfiguration(path: path, configuration: self)

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::SystemInformation",
                                    functionName: "writeConfiguration",
                                    errorTitle: "Execution failure",
                                    error: (ISM::CommandLine::SystemInformation::Default::FailedToWriteTheConfigurationFileToText % {path}),
                                    exception: exception)
            end

            def setCrossToolchainFullyBuilt(@crossToolchainFullyBuilt)
                writeConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::SystemInformation",
                                    functionName: "setCrossToolchainFullyBuilt",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def setHandleChroot(@handleChroot)
                writeConfiguration

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::SystemInformation",
                                    functionName: "setHandleChroot",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

        end

    end

end
