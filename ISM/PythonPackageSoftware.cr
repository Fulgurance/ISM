module ISM

    class PythonPackageSoftware < ISM::SemiVirtualSoftware

        module Default

            MissingPythonGroup = "The Python source installer requires a Python option group."
            PythonOptionPrefix = "Python-"
            PipInstallArguments = "-m pip install --root-user-action=ignore --no-dependencies --target %s %s"
            PythonPackageRequirementFormat = "%s==%s"
            PythonBinDirectory = "bin"
            PythonSharedDataDirectory = "share"
            SystemInstallDirectory = "usr"
            CopyDirectoryContents = "."

        end

        module PackageInstallation

            private def installPythonPackage(source : String, version = String.new)
                Ism.buildSeries = version
                python = ISM::PythonDependency.new(software: @information, versionSeries: version)

                stagingRoot = File.join(builtSoftwareDirectoryPath, Ism.settings.rootPath)
                packagesPath = File.join(stagingRoot, python.sitePackagesDirectory)
                makeDirectory(packagesPath)

                runFile( file:          File.basename(python.executable),
                         arguments:     ISM::PythonPackageSoftware::Default::PipInstallArguments % {Process.quote(packagesPath), Process.quote(source)},
                         path:          Process.quote(File.dirname(python.executable)))

                directoryContent(packagesPath, matchHidden: true).each do |filePath|
                    directoryName = File.basename(filePath)

                    if directoryName == ISM::PythonPackageSoftware::Default::PythonBinDirectory ||
                       directoryName == ISM::PythonPackageSoftware::Default::PythonSharedDataDirectory
                        destinationPath = File.join(stagingRoot, ISM::PythonPackageSoftware::Default::SystemInstallDirectory, directoryName)
                        makeDirectory(destinationPath)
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

        include PackageInstallation

        class Source < ISM::Software

            include ISM::PythonPackageSoftware::PackageInstallation

            def prepareInstallation
                super

                prefix = ISM::PythonPackageSoftware::Default::PythonOptionPrefix

                if !@information.optionGroups.any? { |group| group.options.any? { |name| name.starts_with?(prefix) } }
                    raise ArgumentError.new(ISM::PythonPackageSoftware::Default::MissingPythonGroup)
                end

                # For example, install Pycpio into both selected Python prefixes.
                @information.options.each do |option|
                    if option.active && option.name.starts_with?(prefix)
                        installPythonPackage(source: mainWorkDirectoryPath, version: option.name.lchop(prefix))
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        def preparePythonPackage(version = String.new)
            requirement = ISM::PythonPackageSoftware::Default::PythonPackageRequirementFormat % {@information.name, @information.version}
            installPythonPackage(source: requirement, version: version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepare
            super

            prefix = ISM::PythonPackageSoftware::Default::PythonOptionPrefix

            @information.options.each do |option|
                optionName = option.name

                if optionName.starts_with?(prefix) && option.active
                    preparePythonPackage(version: optionName[prefix.size..-1])
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
