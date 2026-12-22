module ISM
    class PythonPackageSoftware < ISM::SemiVirtualSoftware
        module PackageInstallation

            private def installPythonPackage(source : String, version = String.new)
                Ism.buildSeries = version
                python = ISM::PythonDependency.new(software: @information, versionSeries: version)

                stagingRoot = File.join(stagingPath, Ism.settings.rootPath)
                packagesPath = File.join(stagingRoot, python.sitePackagesDirectory)
                createDirectory(packagesPath)

                runFile( file:          File.basename(python.executable),
                         arguments:     ISM::PythonPackageSoftware::Default::PipInstallArguments % {Process.quote(packagesPath), Process.quote(source)},
                         path:          Process.quote(File.dirname(python.executable)))

                dirContent(packagesPath, matchHidden: true).each do |filePath|
                    directoryName = File.basename(filePath)

                    if directoryName == ISM::PythonPackageSoftware::Default::PythonBinDirectory ||
                       directoryName == ISM::PythonPackageSoftware::Default::PythonSharedDataDirectory
                        destinationPath = File.join(stagingRoot, ISM::PythonPackageSoftware::Default::SystemInstallDirectory, directoryName)
                        createDirectory(destinationPath)
                        copyDirectory(path: File.join(filePath, ISM::PythonPackageSoftware::Default::CopyDirectoryContents), targetPath: destinationPath)
                        deleteDirectory(filePath)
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
