module ISM
    class CommandLine
        # Search only inside a strongly connected component. Each internal edge
        # must be authorized by its owner, including edges through virtual nodes.
        private class CodependencyPlan
            alias Info = Software::Information
            alias Request = Software::Dependency
            alias Inventory = Hash(String, Info)
            alias Score = Tuple(Int32, Int32)
            @targets : Inventory
            @installed : Inventory
            @requirements : Hash(String, Array(Request))

            def initialize(@manager : CommandLine, @members : Array(Info))
                @targets = @members.to_h { |node| {node.hiddenName, node} }

                @requirements = @members.to_h { |node| {node.hiddenName, @manager.installationBranch(node: node, key: node.hiddenName)} }

                @installed = @manager.completedInstalledSoftwares.to_h { |node| {node.hiddenName, node} }
            end

            # Preserve exact release, pass and requested options. External edges
            # remain in the global graph and always point to completed builds.
            private def missing?(request : Request, ready : Inventory) : Bool
                key = request.hiddenName

                unless @targets.has_key?(key)
                    return false
                end

                provider = ready[key]?

                unless provider
                    return true
                end
                # Explicit feature requests must wait for the final variant.
                !request.options.empty? && !@targets[key].same?(provider)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def authorized? : Bool
                @members.all? do |node|
                    !node.passEnabled && @requirements[node.hiddenName].all? do |request|
                        target = @targets[request.hiddenName]?
                        !target || (!target.same?(node) && node.allowCodependencies.includes?(target.fullName) &&
                            request.options.all? { |name| target.option(name) })
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Remove only active optional requirements that currently cannot be
            # met. A mandatory edge to the same target will still block this build.
            private def reduced(node : Info, ready : Inventory) : Info?
                if node.type == "VirtualSoftware"
                    return nil
                end

                candidate = node.clone
                removed = false

                candidate.options.each do |option|
                    unless option.active && !option.isPass
                        next
                    end
                    if (option.dependencies(includeInstalled: true) + option.buildRequirements).any? { |request| missing?(request, ready) }
                        option.active = false
                        removed = true
                    end
                end
                unless removed
                    return nil
                end
                candidate.optionGroups.each do |group|
                    selected = group.options.select { |name| candidate.option(name) }

                    if group.conflict(candidate.fullVersionName, selected)
                        return nil
                    end
                end
                unless candidate.getMissingSelectedDependencies.empty?
                    return nil
                end
                @manager.resolveBuildEnvironment(candidate)
                original = @requirements[node.hiddenName]

                @manager.installationBranch(node: candidate, key: candidate.hiddenName).each do |request|
                    if missing?(request, ready)
                        return nil
                    end
                    unless original.any? do |edge|
                        edge.hiddenName == request.hiddenName && edge.options == request.options &&
                            edge.versionDescriptor == request.versionDescriptor
                    end
                        return nil
                    end
                end
                if review = @manager.securityAssessment
                    if review.policy == Core::Security::Assessment::Default::Strict &&
                        review.exposed(software: candidate, installed: false)
                        return nil
                    end
                end
                candidate
            rescue Core::BuildEnvironment::Conflict
                nil
            end

            private def reusable?(candidate : Info) : Bool
                installed = @installed[candidate.hiddenName]?

                unless installed && !installed.passEnabled && !@manager.blocked?(installed)
                    return false
                end
                if @manager.versionReplacements.has_value?(installed.fullVersionName)
                    return false
                end
                if @manager.buildChanged?(installed: installed)
                    return false
                end
                unless installed.selectedDependencies == candidate.selectedDependencies
                    return false
                end
                if @manager.securityAssessment.try(&.exposed(software: installed, installed: true))
                    return false
                end
                @manager.softwareIsInstalled(candidate)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Completing a ready release can only add capabilities. Take all
            # such steps before considering another temporary build.
            private def finishReady(state : State)
                loop do
                    changed = false

                    @members.each do |node|
                        key = node.hiddenName

                        if node.same?(state.ready[key]?)
                            next
                        end
                        if @requirements[key].any? { |request| missing?(request, state.ready) }
                            next
                        end

                        state.ready[key] = node
                        state.steps << node
                        changed = true
                    end
                    unless changed
                        break
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Minimize temporary builds first, then disabled options. Installed
            # variants cost zero. Never replace a variant with a weaker one.
            def solve : Array(Info)?
                unless authorized?
                    return nil
                end

                queue = [State.new(Inventory.new, [] of Info, {0, 0})]
                seen = Set(Array(Array(String)?)).new

                until queue.empty?
                    @manager.playCalculationAnimation
                    state = queue.delete_at(queue.each_index.min_by { |i| queue[i].score })
                    finishReady(state)
                    if @members.all? { |node| node.same?(state.ready[node.hiddenName]?) }
                        return state.steps
                    end

                    signature = @members.map do |node|
                        state.ready[node.hiddenName]?.try &.options.compact_map { |option| 
                            if option.active
                                option.name
                            end
                         }
                    end

                    unless seen.add?(signature)
                        next
                    end
                    @members.each do |node|
                        key = node.hiddenName
                        current = state.ready[key]?

                        if node.same?(current)
                            next
                        end

                        variant = reduced(node, state.ready)

                        unless variant
                            next
                        end
                        if current
                            unless current.options.all? { |option| !option.active || variant.option(option.name) }
                                next
                            end
                            unless variant.options.any? { |option| option.active && !current.option(option.name) }
                                next
                            end
                        end

                        installed = !current && reusable?(variant)
                        ready = state.ready.dup
                        ready[key] = variant
                        steps = state.steps.dup

                        unless installed
                            steps << variant
                        end

                        disabled = node.options.count { |option| option.active && !variant.option(option.name) }

                        score = {state.score[0] + (installed ? 0 : 1), state.score[1] + disabled}
                        queue << State.new(ready, steps, score)
                    end
                end
                nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
