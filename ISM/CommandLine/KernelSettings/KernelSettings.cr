module ISM

    class CommandLine

        class KernelSettings

            include ISM::Core::Data::Exportable

            getter port : String
            getter name : String
            getter version : String

            def initialize(@port = String.new, @name = String.new, @version = String.new)
            end

            def self.path : String
                return File.join(Ism.hostSettings.targetPath, Path::SettingsDirectory, Filename::SelectedKernel)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep the exact kernel identity even while its installation is being recorded.
            def self.save(software : Software::Information)
                settings = new(port: software.port, name: software.name, version: software.version)
                Dir.mkdir_p(File.dirname(path))
                Core::OperationGuard.publishConfiguration(path: path, configuration: settings)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.selected(identityOnly : Bool = false) : Software::Information
                if !File.exists?(path)
                    return Software::Information.new
                end

                settings = readData(path)
                identity = Software::Information.new(port: settings.port, name: settings.name, version: settings.version)

                # Name and version lookups only need the selection and an existing record.
                if identityOnly
                    if File.file?(identity.installedFilePath) || File.file?(identity.filePath)
                        return identity
                    end

                    return Software::Information.new
                end

                if File.file?(identity.installedFilePath)
                    return Software::Information.loadConfiguration(identity.installedFilePath)
                end

                if File.file?(identity.filePath)
                    return Software::Information.loadConfiguration(identity.filePath)
                end

                return Software::Information.new
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
