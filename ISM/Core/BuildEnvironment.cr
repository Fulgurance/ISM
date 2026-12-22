module ISM

    module Core

        class BuildEnvironment

            module Default

                Missing = "%s requires %s (%s). No permitted release satisfies all active build requirements."
                Conflict = "%s needs conflicting values for %s from %s and %s."
                Changed = "The build providers for %s changed after dependency calculation. Recalculate the installation."
                Unavailable = "The selected build provider %s is missing, incomplete or inconsistent."
                VerificationFailure = "Build environment verification failed.\n\n    Provider: %s\n    Variable: %s\n    Path: %s\n    Offending entry: %s%s\n    Cause: %s"
                LinkDetails = "\n    Symbolic link: %s -> %s"
                LinkLimit = 40
                TooManyLinks = "Circular link or more than %s symbolic links."
                OutsideRoot = "The symbolic link leads above the target root."
                AbsoluteLink = "An absolute link would use the host filesystem before chroot is available."
                MissingEntry = "The entry is missing or inaccessible. %s"
                InvalidOwner = "Owner UID %s is not trusted. Expected UID 0 or %s."
                Writable = "Mode %04o permits group or other writes. Expected neither (for example, 0755)."
                NotDirectory = "Expected a directory."
                NoTraversal = "Cannot traverse directory with mode %04o. Expected search permission."
                NotExecutable = "Expected a regular executable file."
                NoExecution = "Cannot execute file with mode %04o. Expected execute permission."
                MissingRecord = "The provider has no installed record for this executable."
                MissingChecksum = "The installed record has no checksum for this executable."
                ChangedFile = "The executable differs from the provider's recorded SHA-512 checksum."
                ChangedLink = "The symbolic link differs from the provider's recorded target."
                MissingContents = "The provider has no installed entries under this directory."
                RootDirectory = "A build search directory cannot be the target root."
                LinkChecksum = "symlink-sha512:"
                Phase = "Resolving build environments"
                Unresolved = "Cannot resolve the required build variable %s. Check the active dependencies and build settings."
                InvalidExecutable = "Build variable %s must identify an executable by its absolute path."
                Ambiguous = "Select a version for %s. This build has multiple providers."

            end

            class Conflict < ArgumentError
            end

            struct Entry

                getter scope : String
                getter provider : String
                getter name : String
                getter operation : String
                getter path : String

                def initialize(@scope, @provider, @name, @operation, @path)
                end

            end

            getter entries = Array(Entry).new

            def add(consumer : Software::Information, provider : Software::Information, scope : String)
                provider.providedEnvironment.each do |variable|
                    unless variable.scope == Software::ProvidedEnvironmentVariable::Default::Dependency
                        next
                    end

                    path = variable.expand(software: provider)

                    if variable.operation == Software::ProvidedEnvironmentVariable::Default::Set
                        previous = @entries.find do |entry|
                            entry.name == variable.name && entry.path != path &&
                                (scope.empty? || entry.scope.empty? || entry.scope == scope)
                        end
                        if previous
                            raise Conflict.new(Default::Conflict % {consumer.fullVersionName, variable.name, previous.provider, provider.fullVersionName})
                        end
                    end
                    @entries << Entry.new(scope, provider.fullVersionName, variable.name, variable.operation, path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fingerprint : String
                if @entries.empty?
                    return String.new
                end
                fields = @entries.map { |entry| {entry.scope, entry.provider, entry.name, entry.operation, entry.path} }
                return Digest::SHA512.hexdigest(fields.inspect)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def verify(provider : Software::Information, root : String, chroot : Bool = false)
                @entries.each do |entry|
                    unless entry.provider == provider.fullVersionName
                        next
                    end
                    BuildPath.new(entry, provider, root, chroot).verify
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolve one entry in the same filesystem namespace as its build command.
            private class BuildPath

                @link = String.new
                @current = File::SEPARATOR_STRING
                @owner = LibC.geteuid.to_s
                @linkCount = 0
                @finalLink = false

                def initialize(@entry : Entry, @provider : Software::Information, @root : String, @chroot : Bool)
                end

                def verify
                    base = File.realpath(@root)
                    checkDirectory(base, File.info(base))
                    pending = @entry.path.split('/', remove_empty: true)
                    resolved = Array(String).new

                    until pending.empty?
                        part = pending.shift

                        if part == "."
                            next
                        end
                        if part == ".."
                            if resolved.empty?
                                reject(Default::OutsideRoot)
                            end
                            resolved.pop
                            next
                        end

                        @current = File.join([File::SEPARATOR_STRING] + resolved + [part])
                        file = File.join(base, @current)
                        info = File.info(file, follow_symlinks: false)

                        if info.symlink?
                            target = File.readlink(file)
                            @link = Default::LinkDetails % {@current.inspect, target.inspect}
                            checkOwner(info)
                            checkLink(target, pending.empty?)
                            if target.starts_with?('/')
                                unless @chroot || base == File::SEPARATOR_STRING
                                    reject(Default::AbsoluteLink)
                                end
                                resolved.clear
                            end
                            if target.ends_with?("/") && pending.empty?
                                pending << "."
                            end
                            pending = target.split('/', remove_empty: true) + pending
                        elsif pending.empty?
                            checkPermissions(info)
                            verifyDestination(file, info)
                            return
                        else
                            checkDirectory(file, info)
                            resolved << part
                        end
                    end

                    @current = File.join([File::SEPARATOR_STRING] + resolved)

                    if resolved.empty?
                        reject(Default::RootDirectory)
                    end
                    file = File.join(base, @current)
                    info = File.info(file, follow_symlinks: false)
                    checkDirectory(file, info)
                    verifyDestination(file, info)
                rescue exception : File::Error
                    reject(Default::MissingEntry % exception.message.to_s.inspect)
                end

                private def reject(reason : String) : NoReturn
                    raise Conflict.new(Default::VerificationFailure % {@entry.provider, @entry.name, @entry.path, @current.inspect, @link, reason})
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkOwner(info : File::Info)
                    unless info.owner_id == "0" || info.owner_id == @owner
                        reject(Default::InvalidOwner % {info.owner_id, @owner})
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkPermissions(info : File::Info)
                    checkOwner(info)
                    mode = info.permissions.value

                    unless (mode & 0o022).zero?
                        reject(Default::Writable % mode)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkDirectory(file : String, info : File::Info)
                    unless info.directory?
                        reject(Default::NotDirectory)
                    end
                    checkPermissions(info)
                    unless File::Info.executable?(file)
                        reject(Default::NoTraversal % info.permissions.value)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkLink(target : String, final : Bool)
                    @linkCount += 1
                    if @linkCount > Default::LinkLimit
                        reject(Default::TooManyLinks % Default::LinkLimit)
                    end
                    unless final
                        return
                    end
                    record = @provider.installedFiles.find { |item| item.path == @current }

                    unless @finalLink
                        record ||= @provider.installedFiles.find { |item| item.path == @entry.path }
                    end
                    @finalLink = true
                    checksum = record.try(&.checksum)

                    if checksum && checksum.starts_with?(Default::LinkChecksum)
                        unless checksum == "#{Default::LinkChecksum}#{Digest::SHA512.hexdigest(target)}"
                            reject(Default::ChangedLink)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def verifyDestination(file : String, info : File::Info)
                    if Software::ProvidedEnvironmentVariable::Default::Executables.includes?(@entry.name)
                        unless info.file?
                            reject(Default::NotExecutable)
                        end
                        unless File::Info.executable?(file)
                            reject(Default::NoExecution % info.permissions.value)
                        end
                        verifyChecksum(file)
                    else
                        unless info.directory?
                            reject(Default::NotDirectory)
                        end
                        unless File::Info.executable?(file)
                            reject(Default::NoTraversal % info.permissions.value)
                        end
                        declared = "#{@entry.path}/"
                        resolved = "#{@current}/"

                        unless @provider.installedFiles.any? { |item| item.path.starts_with?(resolved) || (!@finalLink && item.path.starts_with?(declared)) }
                            reject(Default::MissingContents)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def verifyChecksum(file : String)
                    record = @provider.installedFiles.find { |item| item.path == @entry.path }

                    if @finalLink || !record
                        record = @provider.installedFiles.find { |item| item.path == @current }
                    end
                    unless record
                        reject(Default::MissingRecord)
                    end
                    unless record.checksum
                        reject(Default::MissingChecksum)
                    end
                    captured = Software::Information::InstalledFile.capture(path: @entry.path, installedPath: file)

                    unless captured && captured.checksum == record.checksum
                        reject(Default::ChangedFile)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

            # Emit only validated identifiers. Existing search paths expand in the child shell.
            def exports(scope : String, overrides : Hash(String, String), explicit : Hash(String, String), prefix : String) : String
                selected = @entries.select { |entry| entry.scope.empty? || entry.scope == scope }

                return String.build do |output|
                    selected.group_by(&.name).each do |name, group|
                        if overrides.has_key?(name) || explicit.has_key?(name)
                            next
                        end
                        output << "export " << name << "="
                        paths = group.uniq(&.path)

                        if paths.first.operation == Software::ProvidedEnvironmentVariable::Default::Set
                            output << Process.quote(File.join(prefix, paths.first.path))
                        else
                            before, after = paths.partition { |entry| entry.operation == Software::ProvidedEnvironmentVariable::Default::Prepend }

                            if !before.empty?
                                output << Process.quote(before.map { |entry| File.join(prefix, entry.path) }.join(':'))
                                output << "\"${" << name << ":+:$" << name << "}\""
                                unless after.empty?
                                    output << ":"
                                end
                            else
                                output << "\"${" << name << ":+$" << name << ":}\""
                            end
                            if !after.empty?
                                output << Process.quote(after.map { |entry| File.join(prefix, entry.path) }.join(':'))
                            end
                        end
                        output << " && "
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

    class CommandLine

        property buildSeries = String.new
        @providedBuild = Core::BuildEnvironment.new

        private def selectBuildProvider(consumer : Software::Information, available : AvailableSoftware,
                                        requirements : Array(Software::Dependency), scope : String, pinned : Bool)
            candidates = available.versions.reject { |item| blocked?(item) || item.providedEnvironment.empty? }
            options = requirements.flat_map(&.options).uniq
            candidates.reject! { |item| !options.all? { |option| item.optionExist(option) } }
            requirements.each do |dependency|
                condition = dependency.versionDescriptor

                if condition.includes?('>') || condition.includes?('<')
                    candidates = AvailableSoftware.new(versions: candidates).getVersionsByCondition(condition)
                elsif !condition.empty?
                    candidates.select! { |item| item.version == condition.lchop('=') }
                end
            end
            if !scope.empty?
                candidates.select! do |item|
                    version = SemanticVersion.parse(item.version)
                    scope == (PythonDependency::Default::SeriesFormat % {version.major, version.minor})
                end
            end
            key = "#{available.fullName}/#{scope}"

            if pinned
                candidates.select! { |item| consumer.providerSelections[key]? == item.version }
            end
            selected = candidates.max_by? { |item| SemanticVersion.parse(item.version) }

            if !selected
                conditions = requirements.map(&.versionDescriptor).concat(options).join(", ")
                raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Missing % {consumer.fullVersionName, available.fullName, conditions})
            end
            review = @securityAssessment

            if review && !pinned
                selected = review.prefer(available: AvailableSoftware.new(versions: candidates), selected: selected, options: options)
            end
            consumer.providerSelections[key] = selected.version
            return selected
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A multi-interpreter installer runs each Python option independently.
        private def providerGroups(consumer : Software::Information, dependencies : Array(Software::Dependency))
            groups = Hash(String, Array(Software::Dependency)).new

            if dependencies.first.fullName == PythonDependency::Default::PackageFullName
                prefix = PythonDependency::Default::OptionPrefix

                consumer.options.each do |option|
                    unless option.active && option.name.starts_with?(prefix)
                        next
                    end
                    members = option.dependencies(allowDeepSearch: true).select do |item|
                        dependencies.any? { |dependency| dependency.same?(item) }
                    end
                    unless members.empty?
                        groups[option.name.lchop(prefix)] = members
                    end
                end
            end
            names = groups.keys.map { |scope| "#{PythonDependency::Default::OptionPrefix}#{scope}" }

            independent = consumer.optionGroups.any? do |group|
                names.all? { |name| group.options.includes?(name) } && (group.maximum || group.options.size) >= names.size
            end
            if groups.size < 2 || !independent
                return {"" => dependencies}
            end
            return groups
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def resolveBuildEnvironment(consumer : Software::Information, pinned : Bool = false)
            result = Core::BuildEnvironment.new

            unless pinned
                consumer.providerSelections.clear
            end
            direct = consumer.installedChoiceDependencies
            direct.each { |item| item.providerVersion = String.new }
            direct.reject! { |item| item.passEnabled || item.fullName == consumer.fullName }
            direct.group_by(&.fullName).each do |name, dependencies|
                available = getAvailableSoftware(name)

                unless available.versions.any? { |item| !item.providedEnvironment.empty? }
                    next
                end
                groups = providerGroups(consumer, dependencies)

                shared = dependencies.reject do |item|
                    groups.any? { |_, members| members.any? { |member| member.same?(item) } }
                end
                groups.each do |scope, members|
                    provider = selectBuildProvider(consumer, available, members + shared, scope, pinned)
                    members.each { |item| item.providerVersion = provider.version }
                    shared.each { |item| 
                        if item.providerVersion.empty?
                            item.providerVersion = provider.version
                        end
                     }
                    result.add(consumer, provider, scope)
                    if pinned
                        installed = completedInstalledSoftwares.find { |item| item.fullVersionName == provider.fullVersionName }

                        if !installed || installed.passEnabled || installed.providedEnvironment != provider.providedEnvironment ||
                           !(members + shared).all? { |dependency| dependency.options.all? { |option| installed.option(option) } }
                            raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Unavailable % provider.fullVersionName)
                        end
                        result.verify(installed, @settings.rootPath, chroot: targetSystemInformation.handleChroot)
                    end
                end
            end
            if pinned && result.fingerprint != consumer.providerFingerprint
                raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Changed % consumer.fullVersionName)
            end
            consumer.providerFingerprint = result.fingerprint
            return result
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Use only values supplied to this build. The host environment may select a different provider.
        def getResolvedBuildVariable(variable : String, explicit = Hash(String, String).new) : String
            value = explicit[variable]? || @buildVariables[variable]?
            override = !value.nil?

            unless value
                entries = @providedBuild.entries.select { |entry| entry.name == variable }
                matching = entries.select { |entry| entry.scope.empty? || entry.scope == @buildSeries }

                if !entries.empty? && matching.empty?
                    raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Ambiguous % variable)
                end
                prefix = targetSystemInformation.handleChroot ? "/" : @settings.rootPath
                before, after = matching.partition { |entry| entry.operation != Software::ProvidedEnvironmentVariable::Default::Append }
                paths = (before + after).map { |entry| File.join(prefix, entry.path) }.uniq

                if paths.size > 1 && !Software::ProvidedEnvironmentVariable::Default::SearchPaths.includes?(variable)
                    raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Ambiguous % variable)
                end
                value = paths.join(':')
            end
            if value.blank?
                raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Unresolved % variable.inspect)
            end
            # Provider executables already passed target-aware symlink and checksum verification.
            if override && Software::ProvidedEnvironmentVariable::Default::Executables.includes?(variable)
                path = targetSystemInformation.handleChroot ? File.join(@settings.rootPath, value) : value

                unless value.starts_with?('/') && File.file?(path) && File::Info.executable?(path)
                    raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::InvalidExecutable % variable)
                end
            end
            return value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def endBuildEnvironment
            @providedBuild = Core::BuildEnvironment.new
            @buildSeries = String.new
            @buildVariables.clear
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
