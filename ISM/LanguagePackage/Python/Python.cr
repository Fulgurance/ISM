module ISM

    abstract class LanguagePackage < ISM::Software

        class Python < LanguagePackage

            def prepareInstallation
                super

                prefix = Default::PythonOptionPrefix

                if !@information.optionGroups.any? { |group| group.options.any? { |name| name.starts_with?(prefix) } }
                    raise ArgumentError.new(Default::MissingPythonGroup)
                end

                project = inSourceBuildPath
                directory = workspaceFile(path: project)
                valid = Default::ProjectFiles.any? do |name|
                    File.info?(File.join(directory, name), follow_symlinks: false).try(&.file?)
                end

                if !valid
                    raise ArgumentError.new(Default::MissingSource % project)
                end

                @information.options.each do |option|
                    if option.active && option.name.starts_with?(prefix)
                        installPythonPackage(source: project, version: option.name.lchop(prefix))
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def installPythonPackage(*, source : String, version : String)
                Ism.buildSeries = version
                python = ISM::PythonDependency.new(software: @information, versionSeries: version)
                stagingRoot = File.join(stagingPath, Ism.hostSettings.targetPath)
                packagesPath = File.join(stagingRoot, python.sitePackagesDirectory)
                arguments = Default::PipInstallArguments + [packagesPath, source]

                createDirectory(path: packagesPath)
                runFile(file: File.basename(python.executable),
                        arguments: Process.quote(arguments),
                        path: Process.quote(File.dirname(python.executable)),
                        environment: Default::PipEnvironment.dup)

                dirContent(path: packagesPath, matchHidden: true).each do |filePath|
                    directoryName = File.basename(filePath)

                    if directoryName == Default::PythonBinDirectory ||
                       directoryName == Default::PythonSharedDataDirectory
                        destinationPath = File.join(stagingRoot, Default::SystemInstallDirectory, directoryName)

                        createDirectory(path: destinationPath)
                        copyDirectory(path: File.join(filePath, Default::CopyDirectoryContents), targetPath: destinationPath)
                        deleteDirectory(path: filePath)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                Ism.buildSeries = String.new
            end

        end
    end
end
