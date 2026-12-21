module ISM

    class PythonDependency

        module Default

            PackageFullName = "@ProgrammingLanguages-Main:Python"
            OptionPrefix = "Python-"
            PassPrefix = "Pass"
            SeriesFormat = "%d.%d"
            InterpreterFormat = "python%s"
            PrivatePrefixFormat = "/usr/lib/python/%s"
            PrivateSitePackagesFormat = "lib/python%s/site-packages"
            GlobalMajorExecutableFormat = "/usr/bin/python%d"
            GlobalMinorExecutableFormat = "/usr/bin/python%s"
            GlobalExecutable = "/usr/bin/python"
            BinDirectory = "bin"
            MissingInstallationText = "No installed Python release satisfies the requirements of %s."

        end

        getter executable : String
        getter sitePackagesDirectory : String

        @root : String

        @root : String

        def initialize(software : ISM::Software::Information, versionSeries : String = String.new)
            selected = ISM::Error.guard { resolveDependency(software: software, versionSeries: versionSeries) }
            release = ISM::Error.guard { SemanticVersion.parse(selected.version) }
            series = ISM::PythonDependency::Default::SeriesFormat % {release.major, release.minor}
            prefix = ISM::PythonDependency::Default::PrivatePrefixFormat % {selected.version}
            privateBin = File.join(prefix, ISM::PythonDependency::Default::BinDirectory)
            privateExecutable = File.join(privateBin, ISM::PythonDependency::Default::InterpreterFormat % {series})
            minorExecutable = ISM::PythonDependency::Default::GlobalMinorExecutableFormat % {series}
            @root = ISM::Error.guard { File.realpath(Ism.settings.rootPath) }
            @offline = @root != File::SEPARATOR_STRING && !Ism.targetSystemInformation.handleChroot

            # A versioned Pip launcher must not follow a later change to /usr/bin/python3.
            if !versionSeries.empty? && selected.installedFilePaths.includes?(privateExecutable)
                @executable = commandPath(privateExecutable)
                @sitePackagesDirectory = File.join(prefix, ISM::PythonDependency::Default::PrivateSitePackagesFormat % {series})
                return
            end

            majorExecutable = ISM::PythonDependency::Default::GlobalMajorExecutableFormat % {release.major}
            candidates = [majorExecutable, minorExecutable, ISM::PythonDependency::Default::GlobalExecutable]
            linked = candidates.find { |candidate| linkTargets?(path: candidate, target: privateExecutable) }
            @executable = commandPath(linked || privateExecutable)
            @sitePackagesDirectory = File.join(prefix, ISM::PythonDependency::Default::PrivateSitePackagesFormat % {series})
        end

        private def resolveDependency(software : ISM::Software::Information, versionSeries : String) : ISM::Software::Information
            fullName = ISM::PythonDependency::Default::PackageFullName
            requirements = software.installedChoiceDependencies.select { |entry| entry.fullName == fullName }

            if !versionSeries.empty?
                option = software.options.find { |entry| entry.active && entry.name == "#{ISM::PythonDependency::Default::OptionPrefix}#{versionSeries}" }

                if option
                    requirements = software.dependencies(unsorted: true).select { |entry| entry.fullName == fullName }
                    requirements.concat(option.dependencies(allowDeepSearch: true).select { |entry| entry.fullName == fullName })
                end
            end

            candidates = Ism.completedInstalledSoftwares.select { |entry| entry.fullName == fullName }

            if requirements.empty?
                candidates.reject!(&.passEnabled)
            end

            requirements.each do |requirement|
                if !requirement.providerVersion.empty? && versionSeries.empty?
                    candidates.select! { |entry| entry.version == requirement.providerVersion }
                end
                condition = requirement.versionDescriptor

                if condition.includes?('<') || condition.includes?('>')
                    candidates = ISM::AvailableSoftware.new(versions: candidates).getVersionsByCondition(condition)
                elsif !condition.empty?
                    candidates.select! { |entry| entry.version == condition.lchop('=') }
                end

                candidates.select! do |entry|
                    compatiblePass = !entry.passEnabled ||
                        (requirement.passEnabled && entry.getEnabledPassNumber >= requirement.getEnabledPass.lchop(ISM::PythonDependency::Default::PassPrefix).to_i)
                    compatibleOptions = requirement.options.all? { |option| ISM::Software::Option.isPassName(option) || entry.option(option) }
                    compatiblePass && compatibleOptions
                end
            end

            scope = software.providerSelections["#{fullName}/#{versionSeries}"]? || software.providerSelections["#{fullName}/"]?

            if scope
                candidates.select! { |entry| entry.version == scope }
            end
            if !versionSeries.empty?
                candidates.select! do |entry|
                    release = SemanticVersion.parse(entry.version)
                    versionSeries == release.major.to_s ||
                        versionSeries == (ISM::PythonDependency::Default::SeriesFormat % {release.major, release.minor})
                end
            end

            return candidates.max_by? { |entry| SemanticVersion.parse(entry.version) } ||
                   raise IO::Error.new(ISM::PythonDependency::Default::MissingInstallationText % {software.fullVersionName})
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def commandPath(path : String) : String
            return @offline ? File.join(@root, path) : path
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def linkTargets?(path : String, target : String) : Bool
            file = File.join(@root, path)
            return File.symlink?(file) && File.realpath(file) == File.join(@root, target)
        rescue File::NotFoundError
            return false
        end

    end

end
