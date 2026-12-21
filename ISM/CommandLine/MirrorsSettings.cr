module ISM

    class CommandLine

        class MirrorsSettings

            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"

                DefaultMirror = "Uk"
                MirrorsSettingsFilePath = "#{Path::SettingsDirectory}#{Filename::MirrorsSettings}"

            end

            include ISM::Core::Data::Exportable

            getter defaultMirror : String

            def initialize(@defaultMirror = Default::DefaultMirror)
            end

            def self.filePath : String
                return "#{Ism.settings.rootPath}#{Default::MirrorsSettingsFilePath}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.generateConfiguration(path = filePath)
                finalPath = path.chomp(path[path.rindex("/")..-1])

                if !Dir.exists?(finalPath)
                    Dir.mkdir_p(finalPath)
                end

                Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

                rescue exception
                    ISM::Error.report(exception,
                                      message: (ISM::CommandLine::MirrorsSettings::Default::FailedToGenerateTheConfigurationFileAtText % {path}))
            end

            def self.loadConfiguration(path = filePath)
                if !File.exists?(path)
                    generateConfiguration(path)
                end

                return readData(path)

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::LoadConfigurationFileFailure % path)
            end

            def writeConfiguration(path = self.class.filePath)
                Core::OperationGuard.publishConfiguration(path: path, configuration: self)

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::WriteConfigurationFileFailure % path)
            end

            def setDefaultMirror(@defaultMirror)
                writeConfiguration

                rescue exception
                    ISM::Error.report(exception)
            end

            def sourcesLink : String
                return ISM::Mirror.sourcesLink(@defaultMirror)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
