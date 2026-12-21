require "set"

module ISM

    module PackageChoices

        module Default

            ExclusiveDependenciesConflictPrefix = "%s declares mutually exclusive dependencies: %s"

        end

        # Collect all demands for one installation plan before expanding group defaults.
        # Example: a later Python-3.12 request must replace a tentative 3.13 default.
        class OptionPlan

            getter names = Set(String).new
            getter groups = Hash(String, Software::Information).new
            getter requests = Hash(String, Set(String)).new
            getter conflict : String? = nil

            alias Request = Tuple(String, String, Array(String))
            getter reused = Hash(Request, String).new
            getter edges = Hash(String, Array(Software::Dependency)).new
            @providers = Hash(String, Software::Information).new

            def initialize(@previous : Hash(String, Array(String)))
            end

            # Each visit uses the same choices so traversal order cannot select a winner.
            def apply(key : String, software : Software::Information, dependency : Software::Dependency)
                unless dependency.passEnabled
                    @providers[key] ||= software
                end
                if software.optionGroups.empty? || dependency.passEnabled
                    return
                end

                @names << software.fullName
                @groups[key] = software
                requested = @requests[key] ||= Set(String).new
                requested.concat(software.toSoftwareDependency.options)
                requested.concat(dependency.options)
                selected = @previous[key]?

                software.options.each do |option|
                    if grouped(key, option.name)
                        option.active = !selected.nil? && selected.includes?(option.name)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def grouped(key : String, name : String) : Bool
                definitions = @groups[key]?.try(&.optionGroups)
                return !definitions.nil? && definitions.any? { |group| group.options.includes?(name) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Follow independent requests only. A tentative selection must never justify itself.
            private def reuse(owner, software, group, roots, versions)
                pending = roots.map(&.hiddenName)
                seen = Set(String).new
                providers = Hash(String, Array(Software::Information)).new

                until pending.empty?
                    key = pending.pop

                    if key == owner || !seen.add?(key)
                        next
                    end
                    if provider = @providers[key]?
                        (providers[provider.fullName] ||= [] of Software::Information) << provider
                    end
                    if dependencies = @edges[key]?
                        dependencies.each do |dependency|
                            version = dependency.providerVersion

                            if version.empty?
                                version = versions[{dependency.fullName, dependency.versionDescriptor, dependency.options.sort}]?
                            end
                            if version && !version.empty?
                                pending << dependency.hiddenName(version)
                            end
                        end
                    end
                end

                selections = Hash(String, Hash(Request, String)).new

                compatible = group.options.select do |name|
                    if Ism.disabledForReuse(software, name)
                        next false
                    end
                    pins = selections[name] = Hash(Request, String).new
                    option = software.options.find { |item| item.name == name }.not_nil!.clone
                    option.active = true
                    branch = option.dependencies(allowDeepSearch: true)
                    !branch.empty? && branch.all? do |dependency|
                        candidates = providers[dependency.fullName]?

                        if !candidates || dependency.passEnabled
                            next false
                        end
                        matches = Software::DependencyGraph.matches(AvailableSoftware.new(versions: candidates), dependency.versionDescriptor)

                        matches = matches.reject do |candidate|
                            Ism.blocked?(candidate) || !(dependency.options - candidate.toSoftwareDependency.options).empty?
                        end
                        if matches.empty?
                            next false
                        end
                        request = {dependency.fullName, dependency.versionDescriptor, dependency.options.sort}
                        preferred = dependency.version

                        if matches.any? { |candidate| candidate.version == preferred }
                            next true
                        end
                        # A build provider or a security decision already has its own binding.
                        if Ism.securityVersions.has_key?(request) || !dependency.providerVersion.empty?
                            next false
                        end
                        if matches.any? { |candidate| !candidate.providedEnvironment.empty? }
                            next false
                        end
                        release = matches.max_by { |candidate| SemanticVersion.parse(candidate.version) }

                        if Ism.securityAssessment.try(&.exposed(software: release, installed: false))
                            next false
                        end
                        pins[request] = release.version
                        true
                    end
                end
                unless compatible.size == 1
                    return [] of String
                end
                @reused.merge!(selections[compatible.first])
                compatible
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep different groups independent and evaluate their limits after merging.
            def resolve(roots, versions) : Hash(String, Array(String))
                result = Hash(String, Array(String)).new

                @groups.each do |key, software|
                    selected = Array(String).new

                    software.optionGroups.each do |group|
                        members = group.selection(@requests[key], software)

                        if members.empty? && group.minimum == 1 && group.defaultOption.empty?
                            members = reuse(key, software, group, roots, versions)
                        end
                        @conflict ||= group.conflict(key, members)
                        selected.concat(members)
                    end

                    result[key] = selected
                end

                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        # Validates provider groups against the packages that would coexist.
        # Example: an installed OpenRC blocks a planned systemd in the same group.
        def self.providerConflict(groups : Array(Tuple(String, Array(String))), present : Set(String),
                                  planned : Set(String), workers : Int32 = System.cpu_count.clamp(1, 4).to_i32,
                                  minimumParallelGroups : Int32 = 128) : String?
            workerCount = {workers, 4, groups.size}.min

            if workerCount < 2 || groups.size < minimumParallelGroups
                return scanProviderGroups(groups, 0, groups.size, present, planned)
            end

            batchSize = (groups.size + workerCount - 1) // workerCount
            batches = Array(Tuple(Thread, Array(String))).new
            start = 0

            while start < groups.size
                stop = Math.min(start + batchSize, groups.size)
                batches << startProviderCheck(groups, start, stop, present, planned)
                start = stop
            end

            # Join every worker and report the first conflict in input order.
            conflict = nil
            error = nil

            batches.each do |thread, result|
                begin
                    thread.join
                    conflict ||= result.first?
                rescue exception
                    error ||= exception
                end
            end

            if error
                raise error
            end

            return conflict
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Starts a worker with its own result buffer and a fixed read-only range.
        # Example: the worker for 0...32 checks only the first 32 groups.
        private def self.startProviderCheck(groups : Array(Tuple(String, Array(String))), start : Int32, stop : Int32,
                                            present : Set(String), planned : Set(String)) : Tuple(Thread, Array(String))
            result = Array(String).new

            thread = Thread.new do
                if conflict = scanProviderGroups(groups, start, stop, present, planned)
                    result << conflict
                end
            end

            return {thread, result}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Finds the first conflicting group in a range without modifying the plan.
        # Example: an unrelated installed group is ignored until its owner or
        # one of its conflicting providers is part of the current plan.
        private def self.scanProviderGroups(groups : Array(Tuple(String, Array(String))), start : Int32, stop : Int32,
                                            present : Set(String), planned : Set(String)) : String?
            (start...stop).each do |index|
                owner, group = groups[index]
                choices = group.uniq.select { |provider| present.includes?(provider) }

                if choices.size > 1 && (planned.includes?(owner) || choices.any? { |provider| planned.includes?(provider) })
                    return (ISM::PackageChoices::Default::ExclusiveDependenciesConflictPrefix % {owner, choices.join(" and ")})
                end
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
