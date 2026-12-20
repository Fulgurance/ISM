module ISM
    class CommandLine
        # Search only inside a strongly connected component. Each internal edge
        # must be authorized by its owner, including edges through virtual nodes.
        private class CodependencyPlan
            alias Info = Software::Information
            alias Request = Software::Dependency
            alias Inventory = Hash(String, Info)
            alias Score = Tuple(Int32, Int32)
            record State, ready : Inventory, steps : Array(Info), score : Score
            @targets : Inventory
            @installed : Inventory
            @requirements : Hash(String, Array(Request))

            def initialize(@manager : CommandLine, @members : Array(Info))
                @targets = @members.to_h { |node| {node.hiddenName, node} }
                @requirements = @members.to_h { |node| {node.hiddenName, node.dependencies(includeInstalled: true)} }
                @installed = @manager.completedInstalledSoftwares.to_h { |node| {node.hiddenName, node} }
            end

            # Preserve exact release, pass and requested options. External edges
            # remain in the global graph and always point to completed builds.
            private def missing?(request : Request, ready : Inventory) : Bool
                key = request.hiddenName
                return false unless @targets.has_key?(key)
                provider = ready[key]?
                return true unless provider
                # Explicit feature requests must wait for the final variant.
                !request.options.empty? && !@targets[key].same?(provider)
            end

            private def authorized? : Bool
                @members.all? do |node|
                    !node.passEnabled && @requirements[node.hiddenName].all? do |request|
                        target = @targets[request.hiddenName]?
                        !target || (!target.same?(node) && node.allowCodependencies.includes?(target.fullName) &&
                            request.options.all? { |name| target.option(name) })
                    end
                end
            end

            # Remove only active optional requirements that currently cannot be
            # met. A mandatory edge to the same target will still block this build.
            private def reduced(node : Info, ready : Inventory) : Info?
                return nil if node.isSystemComponent || node.type == "VirtualSoftware"
                candidate = node.clone
                removed = false
                candidate.options.each do |option|
                    next unless option.active && !option.isPass
                    if option.dependencies(includeInstalled: true).any? { |request| missing?(request, ready) }
                        option.active = false
                        removed = true
                    end
                end
                return nil unless removed
                candidate.optionGroups.each do |group|
                    selected = group.options.select { |name| candidate.option(name) }
                    return nil if group.conflict(candidate.fullVersionName, selected)
                end
                return nil unless candidate.getMissingSelectedDependencies.empty?
                @manager.resolveBuildEnvironment(candidate)
                original = @requirements[node.hiddenName]
                candidate.dependencies(includeInstalled: true).each do |request|
                    return nil if missing?(request, ready)
                    return nil unless original.any? do |edge|
                        edge.hiddenName == request.hiddenName && edge.options == request.options &&
                            edge.versionDescriptor == request.versionDescriptor
                    end
                end
                if review = @manager.securityAssessment
                    return nil if review.policy == Core::Security::Assessment::Default::Strict &&
                        review.exposed(software: candidate, installed: false)
                end
                candidate
            rescue Core::BuildEnvironment::Conflict
                nil
            end

            private def reusable?(candidate : Info) : Bool
                installed = @installed[candidate.hiddenName]?
                return false unless installed && !installed.passEnabled && !@manager.blocked?(installed)
                return false if @manager.versionReplacements.has_value?(installed.fullVersionName)
                return false if @manager.buildChanged?(installed: installed)
                return false unless installed.selectedDependencies == candidate.selectedDependencies
                return false if @manager.securityAssessment.try(&.exposed(software: installed, installed: true))
                @manager.softwareIsInstalled(candidate)
            end

            # Completing a ready release can only add capabilities. Take all
            # such steps before considering another temporary build.
            private def finishReady(state : State)
                loop do
                    changed = false
                    @members.each do |node|
                        key = node.hiddenName
                        next if node.same?(state.ready[key]?)
                        next if @requirements[key].any? { |request| missing?(request, state.ready) }
                        state.ready[key] = node
                        state.steps << node
                        changed = true
                    end
                    break unless changed
                end
            end

            # Minimize temporary builds first, then disabled options. Installed
            # variants cost zero. Never replace a variant with a weaker one.
            def solve : Array(Info)?
                return nil unless authorized?
                queue = [State.new(Inventory.new, [] of Info, {0, 0})]
                seen = Set(Array(Array(String)?)).new
                until queue.empty?
                    @manager.playCalculationAnimation
                    state = queue.delete_at(queue.each_index.min_by { |i| queue[i].score })
                    finishReady(state)
                    return state.steps if @members.all? { |node| node.same?(state.ready[node.hiddenName]?) }
                    signature = @members.map do |node|
                        state.ready[node.hiddenName]?.try &.options.compact_map { |option| option.name if option.active }
                    end
                    next unless seen.add?(signature)
                    @members.each do |node|
                        key = node.hiddenName
                        current = state.ready[key]?
                        next if node.same?(current)
                        variant = reduced(node, state.ready)
                        next unless variant
                        if current
                            next unless current.options.all? { |option| !option.active || variant.option(option.name) }
                            next unless variant.options.any? { |option| option.active && !current.option(option.name) }
                        end
                        installed = !current && reusable?(variant)
                        ready = state.ready.dup
                        ready[key] = variant
                        steps = state.steps.dup
                        steps << variant unless installed
                        disabled = node.options.count { |option| option.active && !variant.option(option.name) }
                        score = {state.score[0] + (installed ? 0 : 1), state.score[1] + disabled}
                        queue << State.new(ready, steps, score)
                    end
                end
                nil
            end
        end
    end
end
