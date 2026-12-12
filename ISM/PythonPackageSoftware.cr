module ISM

    class PythonPackageSoftware < ISM::SemiVirtualSoftware

        module Default

            PythonPackageFullName = "@ProgrammingLanguages-Main:Python"
            PythonOptionPrefix = "Python-"
            PythonVersionSeriesFormat = "%d.%d"
            PythonExecutableFormat = "python%s"
            PythonPrefixFormat = "/usr/lib/python/%s"
            PythonSitePackagesFormat = "lib/python%s/site-packages"
            LegacyPythonSitePackagesFormat = "/usr/lib/python%s/site-packages"
            LegacyPythonBinDirectory = "/usr/bin"
            PythonPathVariable = "PATH"
            PythonBinarySearchPathFormat = "%s:$PATH"
            PipInstallArguments = "-m pip install --root-user-action=ignore --no-dependencies --target %s %s"
            PythonPackageRequirementFormat = "%s==%s"
            MissingPythonReleaseText = "No installed Python release satisfies the dependencies for %s (Python %s)."
            PythonBinDirectory = "bin"
            PythonSharedDataDirectory = "share"
            SystemInstallDirectory = "usr"
            CopyDirectoryContents = "."

        end

        module PackageInstallation

            private def installPythonPackage(source : String, version = String.new)
                python = installedPythonForPackage(version: version)
                release = SemanticVersion.parse(python.version)
                series = ISM::PythonPackageSoftware::Default::PythonVersionSeriesFormat % {release.major, release.minor}
                executable = ISM::PythonPackageSoftware::Default::PythonExecutableFormat % {series}
                prefix = ISM::PythonPackageSoftware::Default::PythonPrefixFormat % {python.version}
                pythonBin = File.join(prefix, ISM::PythonPackageSoftware::Default::PythonBinDirectory)
                sitePackages = File.join(prefix, ISM::PythonPackageSoftware::Default::PythonSitePackagesFormat % {series})

                legacyBin = ISM::PythonPackageSoftware::Default::LegacyPythonBinDirectory
                if !python.installedFilePaths.includes?(File.join(pythonBin, executable)) &&
                   python.installedFilePaths.includes?(File.join(legacyBin, executable))
                    pythonBin = legacyBin
                    sitePackages = ISM::PythonPackageSoftware::Default::LegacyPythonSitePackagesFormat % {series}
                end

                if !Ism.targetSystemInformation.handleChroot && Ism.settings.rootPath != File::SEPARATOR_STRING
                    pythonBin = File.join(Ism.settings.rootPath, pythonBin)
                end

                stagingRoot = File.join(builtSoftwareDirectoryPath, Ism.settings.rootPath)
                packagesPath = File.join(stagingRoot, sitePackages)
                makeDirectory(packagesPath)

                runFile( file:          executable,
                         arguments:     ISM::PythonPackageSoftware::Default::PipInstallArguments % {Process.quote(packagesPath), Process.quote(source)},
                         path:          Process.quote(pythonBin),
                         environment:   {ISM::PythonPackageSoftware::Default::PythonPathVariable => (ISM::PythonPackageSoftware::Default::PythonBinarySearchPathFormat % {pythonBin})})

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
            end

            private def installedPythonForPackage(version : String) : ISM::Software::Information
                fullName = ISM::PythonPackageSoftware::Default::PythonPackageFullName
                requirements = @information.dependencies(unsorted: true).select { |dependency| dependency.fullName == fullName }
                pythonOption = @information.options.find do |option|
                    option.active && option.name == "#{ISM::PythonPackageSoftware::Default::PythonOptionPrefix}#{version}"
                end

                if pythonOption
                    requirements.concat(pythonOption.dependencies(allowDeepSearch: true).select { |dependency| dependency.fullName == fullName })
                end

                candidates = Ism.completedInstalledSoftwares.select { |software| software.fullName == fullName && !software.passEnabled }
                if requirements.empty? && version.empty?
                    candidates.select! { |software| SemanticVersion.parse(software.version).major == 3 }
                end
                available = ISM::AvailableSoftware.new(versions: candidates)
                requirements.each do |requirement|
                    condition = requirement.requiredVersion
                    if !condition.empty?
                        allowed = available.getVersionsByCondition(condition).map(&.version).to_set
                        candidates.select! { |software| software.version == condition.lchop('=') || allowed.includes?(software.version) }
                    end

                    candidates.select! { |software| requirement.options.all? { |option| software.option(option) } }
                end

                if !version.empty?
                    candidates.select! do |software|
                        release = SemanticVersion.parse(software.version)
                        version == (ISM::PythonPackageSoftware::Default::PythonVersionSeriesFormat % {release.major, release.minor})
                    end
                end

                selected = candidates.max_by? { |software| SemanticVersion.parse(software.version) }
                if !selected
                    raise IO::Error.new(ISM::PythonPackageSoftware::Default::MissingPythonReleaseText % {@information.fullVersionName, version})
                end

                return selected
            end

        end

        include PackageInstallation

        class Source < ISM::Software

            include ISM::PythonPackageSoftware::PackageInstallation

            def prepareInstallation
                super

                installPythonPackage(source: mainWorkDirectoryPath)
            end

        end

        def preparePythonPackage(version = String.new)
            requirement = ISM::PythonPackageSoftware::Default::PythonPackageRequirementFormat % {@information.name, @information.version}
            installPythonPackage(source: requirement, version: version)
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
        end

    end

end
