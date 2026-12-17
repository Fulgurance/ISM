module ISM

    module Core

        class BuildEnvironment

            module Default

                Missing = "%s requires %s (%s). No permitted release satisfies all active build requirements."
                Conflict = "%s needs conflicting values for %s from %s and %s."
                Changed = "The build providers for %s changed after dependency calculation. Recalculate the installation."
                Unavailable = "The selected build provider %s is missing, incomplete or inconsistent."
                Unsafe = "Cannot verify the build path %s supplied by %s."
                Phase = "Resolving build environments"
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
                    path = variable.expand(provider)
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
            end

            def fingerprint : String
                return String.new if @entries.empty?
                fields = @entries.map { |entry| {entry.scope, entry.provider, entry.name, entry.operation, entry.path} }
                return Digest::SHA512.hexdigest(fields.inspect)
            end

            # Check against completed installation records inside the target root.
            def verify(provider : Software::Information, root : String)
                base = File.realpath(root)
                @entries.each do |entry|
                    next unless entry.provider == provider.fullVersionName
                    error = Conflict.new(Default::Unsafe % {entry.path, entry.provider})
                    file = base
                    entry.path.lchop('/').split('/').each do |component|
                        file = File.join(file, component)
                        info = File.info?(file, follow_symlinks: false)
                        if !info || info.symlink? || !{"0", LibC.geteuid.to_s}.includes?(info.owner_id) || (info.permissions.value & 0o022) != 0
                            raise error
                        end
                    end

                    record = provider.installedFiles.find { |item| item.path == entry.path }
                    if Software::ProvidedEnvironmentVariable::Default::Executables.includes?(entry.name)
                        raise error unless record && File.file?(file) && File::Info.executable?(file)
                        captured = Software::Information::InstalledFile.capture(path: entry.path, installedPath: file)
                        raise error unless captured && captured.checksum && captured.checksum == record.checksum
                    else
                        prefix = "#{entry.path}/"
                        raise error unless File.directory?(file) && provider.installedFiles.any? { |item| item.path.starts_with?(prefix) }
                    end
                end
            end

            # Emit only validated identifiers. Existing search paths expand in the child shell.
            def exports(scope : String, overrides : Hash(String, String), explicit : Hash(String, String), prefix : String) : String
                selected = @entries.select { |entry| entry.scope.empty? || entry.scope == scope }
                return String.build do |output|
                    selected.group_by(&.name).each do |name, group|
                        next if overrides.has_key?(name) || explicit.has_key?(name)
                        output << "export " << name << "="
                        paths = group.uniq(&.path)
                        if paths.first.operation == Software::ProvidedEnvironmentVariable::Default::Set
                            output << Process.quote(File.join(prefix, paths.first.path))
                        else
                            before, after = paths.partition { |entry| entry.operation == Software::ProvidedEnvironmentVariable::Default::Prepend }
                            if !before.empty?
                                output << Process.quote(before.map { |entry| File.join(prefix, entry.path) }.join(':'))
                                output << "\"${" << name << ":+:$" << name << "}\""
                                output << ":" unless after.empty?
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
        end

        # A multi-interpreter installer runs each Python option independently.
        private def providerGroups(consumer : Software::Information, dependencies : Array(Software::Dependency))
            groups = Hash(String, Array(Software::Dependency)).new
            if dependencies.first.fullName == PythonDependency::Default::PackageFullName
                prefix = PythonDependency::Default::OptionPrefix
                consumer.options.each do |option|
                    next unless option.active && option.name.starts_with?(prefix)
                    members = option.dependencies(allowDeepSearch: true).select do |item|
                        dependencies.any? { |dependency| dependency.same?(item) }
                    end
                    groups[option.name.lchop(prefix)] = members unless members.empty?
                end
            end
            names = groups.keys.map { |scope| "#{PythonDependency::Default::OptionPrefix}#{scope}" }
            independent = consumer.optionGroups.any? do |group|
                names.all? { |name| group.options.includes?(name) } && (group.maximum || group.options.size) >= names.size
            end
            return {"" => dependencies} if groups.size < 2 || !independent
            return groups
        end

        def resolveBuildEnvironment(consumer : Software::Information, pinned : Bool = false)
            result = Core::BuildEnvironment.new
            consumer.providerSelections.clear unless pinned
            direct = consumer.installedChoiceDependencies
            direct.each { |item| item.providerVersion = String.new }
            direct.reject! { |item| item.passEnabled || item.fullName == consumer.fullName }
            direct.group_by(&.fullName).each do |name, dependencies|
                available = getAvailableSoftware(name)
                next unless available.versions.any? { |item| !item.providedEnvironment.empty? }
                groups = providerGroups(consumer, dependencies)
                shared = dependencies.reject do |item|
                    groups.any? { |_, members| members.any? { |member| member.same?(item) } }
                end
                groups.each do |scope, members|
                    provider = selectBuildProvider(consumer, available, members + shared, scope, pinned)
                    members.each { |item| item.providerVersion = provider.version }
                    shared.each { |item| item.providerVersion = provider.version if item.providerVersion.empty? }
                    result.add(consumer, provider, scope)
                    if pinned
                        installed = completedInstalledSoftwares.find { |item| item.fullVersionName == provider.fullVersionName }
                        if !installed || installed.passEnabled || installed.providedEnvironment != provider.providedEnvironment ||
                           !(members + shared).all? { |dependency| dependency.options.all? { |option| installed.option(option) } }
                            raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Unavailable % provider.fullVersionName)
                        end
                        result.verify(installed, @settings.rootPath)
                    end
                end
            end
            if pinned && result.fingerprint != consumer.providerFingerprint
                raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Changed % consumer.fullVersionName)
            end
            consumer.providerFingerprint = result.fingerprint
            return result
        end

        # An API helper must launch the same tool its child processes receive.
        def buildExecutable(name : String, fallback : String, explicit = Hash(String, String).new) : String
            override = explicit[name]? || @buildVariables[name]?
            return override if override
            paths = @providedBuild.entries.select { |entry| entry.name == name }
            return fallback if paths.empty?
            selected = paths.find { |entry| entry.scope.empty? || entry.scope == @buildSeries }
            if !selected
                raise Core::BuildEnvironment::Conflict.new(Core::BuildEnvironment::Default::Ambiguous % name)
            end
            return targetSystemInformation.handleChroot ? selected.path : File.join(@settings.rootPath, selected.path)
        end

        def endBuildEnvironment
            @providedBuild = Core::BuildEnvironment.new
            @buildSeries = String.new
            @buildVariables.clear
        end

    end

end
