module ISM
    class CommandLine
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

            unless member
                return branch.reject(&.passEnabled)
            end

            branch.each do |dependency|
                if version = @bootstrapVersions[dependency.fullName]?
                    dependency.providerVersion = version
                    node.bootstrapReleases[dependency.fullName] = version
                end
            end

            unless node.passEnabled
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

        private def bootstrapRelease(name : String, requests : Array(Software::Dependency), recorded : Array(Software::Information)) : String?
            available = permitted(available: getAvailableSoftware(userEntry: name))
            options = requests.flat_map(&.options).uniq
            pins = recorded.map(&.version).uniq
            candidates = available.versions.select { |item| item.architectures.includes?(@settings.systemTargetArchitecture) }

            unless requests.any?(&.passEnabled) || candidates.any? { |item| item.options.any?(&.isPass) }
                return nil
            end

            requests.each do |dependency|
                matches = Software::DependencyGraph.matches(available: available, requirement: dependency.versionDescriptor).map(&.version)
                candidates.select! { |item| matches.includes?(item.version) }

                if approved = @securityVersions[{name, dependency.versionDescriptor, dependency.options.sort}]?
                    candidates.select! { |item| item.version == approved }
                end
            end

            candidates.select! do |item|
                pins.all? { |pin| pin == item.version } && options.all? { |option| item.optionExist(optionName: option) }
            end

            selected = candidates.max_by?(&.versionRank)

            unless selected
                constraints = requests.map(&.versionDescriptor).uniq + pins + options
                raise BootstrapConflict.new(message: Default::BootstrapConflict % {name, constraints.join(", ")})
            end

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
            requirements = Hash(String, Array(Software::Dependency)).new
            boundary = nil

            if @settings.rootPath != "/" && !@systemInformation.crossToolchainFullyBuilt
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
                                (requirements[dependency.fullName] ||= [] of Software::Dependency) << dependency
                            end

                            target = dependency.hiddenName

                            if plan.has_key?(target)
                                queue << target
                            end
                        end
                    end

                    recorded = completedInstalledSoftwares.select(&.passEnabled).group_by(&.fullName)

                    (requirements[owner.fullName] ||= [] of Software::Dependency) << owner.toSoftwareDependency

                    requirements.each do |name, requests|
                        if release = bootstrapRelease(name: name, requests: requests, recorded: recorded[name]? || [] of Software::Information)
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
                    if item.passEnabled && !members.includes?(key)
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
