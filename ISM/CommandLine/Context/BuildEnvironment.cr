module ISM

    module CommandLine::Context

        property buildSeries = String.new
        @providedBuild = Core::BuildEnvironment.new

        private def selectBuildProvider(consumer : Software::Information, available : AvailableSoftware,
                                        requirements : Array(Software::Dependency), scope : String, pinned : Bool)
            candidates = available.versions.reject { |item| blocked?(item) || item.providedEnvironment.empty? }

            options = requirements.flat_map(&.options).uniq

            candidates.reject! { |item| !options.all? { |option| item.optionExist(option) } }
            requirements.each do |dependency|
                condition = dependency.versionDescriptor

                if condition.starts_with?('[') || condition.includes?('>') || condition.includes?('<')
                    candidates = AvailableSoftware.new(versions: candidates).getVersionsByCondition(condition)
                elsif !condition.empty?
                    candidates.select! { |item| item.version == condition.lchop('=') }
                end
            end
            if !scope.empty?
                candidates.select! do |item|
                    scope == item.versionFamily
                end
            end

            key = "#{available.fullName}/#{scope}"

            if !pinned && @bootstrapMembers.includes?(consumer.hiddenName)
                if selectedVersion = @bootstrapVersions[available.fullName]?
                    if requirements.all? { |dependency| bootstrapApplies(dependency: dependency, version: selectedVersion) }
                        candidates.select! { |item| item.version == selectedVersion }
                    end
                end
            end

            if pinned
                candidates.select! { |item| consumer.providerSelections[key]? == item.version }
            end

            selected = candidates.max_by? { |item| item.versionRank }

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

                    members = option.buildRequirements.select do |item|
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

            direct = consumer.buildDependencies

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
                        result.verify(installed, @hostSettings.targetPath, chroot: targetSystemInformation.handleChroot)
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

                prefix = targetSystemInformation.handleChroot ? "/" : @hostSettings.targetPath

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
                path = targetSystemInformation.handleChroot ? File.join(@hostSettings.targetPath, value) : value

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
