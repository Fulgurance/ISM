module ISM

    module CommandLine::Context

        private class BootstrapConflict < Exception
        end

        @bootstrapMembers = Set(String).new
        @bootstrapVersions = Hash(String, String).new
        @bootstrapBoundary : String?

        # Only the selected provider's dependency tree can request temporary builds.
        # Read each pass's own dependencies when visiting that pass, never on a later final build.
        def installationBranch(node : Software::Information, key : String)
            member = @bootstrapMembers.includes?(key)
            branch = node.dependencies(includeInstalled: true, includePasses: false).map(&.clone)

            node.bootstrapReleases.clear

            node.buildDependencies.each do |requirement|
                shared = branch.any? do |entry|
                    entry.fullName == requirement.fullName && entry.versionDescriptor == requirement.versionDescriptor &&
                        entry.options == requirement.options && entry.providerVersion == requirement.providerVersion
                end

                if shared
                    next
                end

                edge = requirement.clone
                edge.buildOnly = true
                branch << edge
            end

            unless member
                return branch.reject { |entry| entry.passEnabled && !entry.buildOnly }
            end

            branch.each do |dependency|
                if version = @bootstrapVersions[dependency.fullName]?
                    unless bootstrapApplies(dependency: dependency, version: version)
                        next
                    end

                    dependency.providerVersion = version
                    node.bootstrapReleases[dependency.fullName] = version
                end
            end

            if !node.passEnabled && @bootstrapVersions[node.fullName]? == node.version
                node.options.each do |option|
                    if option.isPass
                        temporary = node.toSoftwareDependency
                        temporary.options << option.name
                        branch << temporary
                    end
                end
            end

            branch
        rescue failure
            ISM::Error.propagate(failure)
        end

        # Trace the declared cross-toolchain stage without following future native tools.
        private def crossBuilds(plan : Hash(String, Software::Information)) : Set(String)
            cross = Set(String).new
            boundary = @bootstrapBoundary
            edges = @orderedBranches

            unless boundary && edges && (owner = plan[boundary]?)
                return cross
            end

            stages = Software::Publication.stages(software: owner)
            roots = plan.select do |key, item|
                @bootstrapMembers.includes?(key) && stages[{item.fullName, item.getEnabledPass}]? == Software::Publication::Default::Stages.first
            end
            queue = roots.keys

            until queue.empty?
                key = queue.pop

                unless cross.add?(key)
                    next
                end

                edges[key].each do |edge|
                    if !edge.buildOnly && plan.has_key?(edge.hiddenName)
                        queue << edge.hiddenName
                    end
                end
            end

            cross
        rescue failure
            ISM::Error.propagate(failure)
        end

        # An explicit family in a separate installation slot can use its own final release.
        # A temporary pass must always use the single bootstrap release.
        private def bootstrapApplies(dependency : Software::Dependency, version : String) : Bool
            if dependency.passEnabled
                return true
            end

            selector = Software::Versions::Default::Selector.match(dependency.versionDescriptor)

            unless selector
                return true
            end

            history = Software::Versions.current(port: dependency.port, name: dependency.name)

            history.policy == Software::Versions::Default::Single || history.family(version: version) == selector[1]
        rescue failure
            ISM::Error.propagate(failure)
        end

        private alias BootstrapRequest = Tuple(Software::Information, Software::Dependency)

        private def bootstrapRequirement(dependency : Software::Dependency)
            expression = dependency.versionDescriptor
            parts = [] of String

            if selector = Software::Versions::Default::Selector.match(expression)
                parts << Default::BootstrapFamily % selector[1]
                expression = expression.lchop(selector[0])
            end

            if expression.starts_with?(">=") && !expression.includes?(Software::Versions::Default::Range)
                parts << Default::BootstrapMinimum % expression.lchop(">=")
            elsif !expression.empty?
                parts << expression
            elsif parts.empty?
                parts << Default::BootstrapAny
            end

            parts.concat(dependency.options).join(Default::BootstrapSeparator)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def bootstrapReason(available, sources, recorded)
            lines = [Default::BootstrapConflict, String.new, Default::BootstrapAvailable.colorize(Core::Colour::Default::White).to_s]

            if available.versions.empty?
                lines << Default::BootstrapIndent + Default::BootstrapNone % available.fullName
            end

            available.versions.each do |item|
                lines << Default::BootstrapIndent + item.colouredFullVersionName
            end

            lines << String.new << Default::BootstrapRequired.colorize(Core::Colour::Default::White).to_s
            sources.group_by { |parent, _| parent.hiddenName }.each_value do |entries|
                parent = entries.first[0]
                label = parent.colouredFullVersionName

                if parent.passEnabled
                    label += Default::BootstrapSeparator + parent.getEnabledPass
                end

                lines << Default::BootstrapIndent + label
                entries.map { |_, dependency| bootstrapRequirement(dependency: dependency) }.uniq.each do |text|
                    lines << Default::BootstrapDetail + text.colorize(Core::Colour::Default::Amber).to_s
                end
            end

            unless recorded.empty?
                lines << String.new << Default::BootstrapRecorded.colorize(Core::Colour::Default::White).to_s
                recorded.each do |item|
                    lines << Default::BootstrapIndent + item.colouredFullVersionName + Default::BootstrapSeparator + item.getEnabledPass
                end
            end

            lines.join(Default::BootstrapNewline)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def bootstrapRelease(name : String, sources : Array(BootstrapRequest), recorded : Array(Software::Information)) : String?
            requests = sources.map(&.[1])
            available = permitted(available: getAvailableSoftware(userEntry: name))
            pins = recorded.map(&.version).uniq
            candidates = available.versions.select { |item| item.architectures.includes?(@hostSettings.architecture) }

            unless requests.any?(&.passEnabled) || candidates.any? { |item| item.options.any?(&.isPass) }
                return nil
            end

            constraints = requests.map do |dependency|
                matches = Software::DependencyGraph.matches(available: available, requirement: dependency.versionDescriptor).map(&.version)
                approved = @securityVersions[{name, dependency.versionDescriptor, dependency.options.sort}]?

                {dependency, matches, approved}
            end

            candidates.select! do |item|
                required = constraints.select { |dependency, _, _| bootstrapApplies(dependency: dependency, version: item.version) }

                !required.empty? && pins.all? { |pin| pin == item.version } && required.all? do |dependency, matches, approved|
                    matches.includes?(item.version) && (!approved || approved == item.version) &&
                        dependency.options.all? { |option| item.optionExist(optionName: option) }
                end
            end

            selected = candidates.max_by?(&.versionRank)

            unless selected
                message = bootstrapReason(available: available, sources: sources, recorded: recorded)

                raise BootstrapConflict.new(message: message)
            end

            options = requests.select { |dependency| bootstrapApplies(dependency: dependency, version: selected.version) }.flat_map(&.options).uniq

            if review = @securityAssessment
                selected = review.prefer(available: AvailableSoftware.new(versions: candidates), selected: selected, options: options)
            end

            selected.version
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def refreshBootstrap(plan, edges) : Bool
            members = Set(String).new
            versions = Hash(String, String).new
            requirements = Hash(String, Array(BootstrapRequest)).new
            boundary = nil

            if @hostSettings.targetPath != "/" && !@systemInformation.crossToolchainFullyBuilt
                owners = plan.values.select { |node| !node.passEnabled && node.resources.has_key?("BOOTSTRAP") }

                if owner = owners.first?
                    provider = @registry.choices(key: Software::Publication::Default::Bootstrap)
                    stages = Software::Publication.stages(software: owner)

                    unless owners.size == 1 && provider == [owner.fullName] && stages[{owner.fullName, ""}]? == Software::Publication::Default::Stages.last
                        raise BootstrapConflict.new(message: Default::BootstrapScope % owner.fullVersionName)
                    end

                    boundary = owner.hiddenName
                    queue = [boundary]

                    until queue.empty?
                        key = queue.pop

                        unless members.add?(key)
                            next
                        end

                        parent = plan[key]

                        edges[key].each do |dependency|
                            # Synthetic self passes follow the chosen release and cannot constrain it.
                            synthetic = !parent.passEnabled && dependency.passEnabled && parent.fullName == dependency.fullName

                            unless synthetic
                                (requirements[dependency.fullName] ||= [] of BootstrapRequest) << {parent, dependency}
                            end

                            target = dependency.hiddenName

                            if plan.has_key?(target)
                                queue << target
                            end
                        end
                    end

                    recorded = completedInstalledSoftwares.select(&.passEnabled).group_by(&.fullName)

                    (requirements[owner.fullName] ||= [] of BootstrapRequest) << {owner, owner.toSoftwareDependency}

                    requirements.each do |name, requests|
                        if release = bootstrapRelease(name: name, sources: requests, recorded: recorded[name]? || [] of Software::Information)
                            versions[name] = release
                        end
                    end
                end
            end

            changed = members != @bootstrapMembers || versions != @bootstrapVersions
            @bootstrapMembers = members
            @bootstrapVersions = versions
            @bootstrapBoundary = boundary

            unless changed
                plan.each do |key, item|
                    if item.passEnabled && (!members.includes?(key) || versions[item.fullName]? != item.version)
                        raise BootstrapConflict.new(message: Default::BootstrapScope % key)
                    end
                end
            end

            changed
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
