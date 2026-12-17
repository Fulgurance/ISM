module ISM

    class CommandLine

        def getRequiredDependencies(softwares : Array(Software::Information), allowRebuild = false, allowDeepSearch = false, allowSkipUnavailable = false, skipSystemComponents = false, checkPackageChoices = true) : Hash(String, Software::Information)

            if @planningSoftware
                softwares.each do |software|
                    if blocked?(software)
                        return rejectPackageChoice(Default::PreferenceText::Blocked % software.fullVersionName, allowSkipUnavailable)
                    end
                end
            end

            choices = Hash(String, Array(String)).new
            visited = Set(Hash(String, Array(String))).new

            loop do
                if !visited.add?(choices)
                    return rejectPackageChoice(Default::OptionSelectionCycle, allowSkipUnavailable)
                end

                optionPlan = PackageChoices::OptionPlan.new(choices)
                plan, invalid, providerConflict = expandDependencies(softwares, allowRebuild, allowDeepSearch, skipSystemComponents, checkPackageChoices, optionPlan)
                progress = @softwareCalculation
                if progress
                    progress.checkConflicts(planned: plan.size)
                end

                preserveInstalledOptions(plan, optionPlan)
                selected = optionPlan.resolve
                review = @securityAssessment
                if review
                    selected.each do |key, options|
                        software = plan[key]?
                        if software
                            review.saferDefaults(software: software, requested: optionPlan.requests[key], selected: options)
                        end
                    end
                end

                if selected != choices
                    choices = selected
                    next
                end

                conflict = optionPlan.conflict

                if conflict
                    return rejectPackageChoice(conflict, allowSkipUnavailable)
                end

                if providerConflict
                    return rejectPackageChoice(providerConflict, allowSkipUnavailable)
                end

                return validateDependencies(plan, invalid, allowSkipUnavailable, checkPackageChoices)
            end

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getRequiredDependencies",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Rebuild the reachable graph from its roots so replaced defaults leave no stale dependencies.
        private def expandDependencies(softwares : Array(Software::Information), allowRebuild : Bool,
                                       allowDeepSearch : Bool, skipSystemComponents : Bool,
                                       checkPackageChoices : Bool, optionPlan : PackageChoices::OptionPlan)
            progress = @softwareCalculation
            dependencyHash = Hash(String, Software::Information).new
            currentDependencies = softwares.map { |entry| entry.toSoftwareDependency}
            nextDependencies = Array(Software::Dependency).new
            invalidDependencies = Array(Software::Information).new
            resolvedVersions = Hash(Tuple(String, String, Array(String)), String).new
            providerConflict = nil
            processedRequests = Set(Tuple(String, Array(String))).new
            rootsByKey = softwares.to_h { |software| {software.hiddenName, software} }
            rootKeys = rootsByKey.keys.to_set

            if !skipSystemComponents
                @components.each do |component|
                    if !component.isConfigured
                        cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        ISM::Core::Notification.unconfiguredSystemComponent(component)
                        exitProgram(code: ISM::Core::ExitCode::UnconfiguredSystemComponent)
                    end
                end
            end

            loop do

                playCalculationAnimation

                if currentDependencies.empty?
                    break
                end

                currentDependencies.each_with_index do |dependency, index|
                    if progress
                        pending = currentDependencies.size - index - 1 + nextDependencies.size
                        progress.request(port: dependency.port, software: dependency.name, pass: dependency.getEnabledPass, pending: pending, planned: dependencyHash.size)
                    else
                        playCalculationAnimation
                    end

                    versionKey = {dependency.fullName, dependency.versionDescriptor, dependency.options.sort}
                    resolvedVersion = dependency.providerVersion
                    if resolvedVersion.empty?
                        resolvedVersion = resolvedVersions[versionKey] ||= dependency.version
                    end
                    # Wait for the option plan to settle before rejecting a missing release.
                    if resolvedVersion.empty?
                        invalidDependencies << Software::Information.new(port: dependency.port, name: dependency.name, version: dependency.requiredVersion)
                        next
                    end

                    key = dependency.hiddenName(resolvedVersion)

                    # Identical requests need only one metadata lookup per plan.
                    if checkPackageChoices && !processedRequests.add?({key, dependency.options.sort})
                        next
                    end

                    dependencyInformation = dependency.information(resolvedVersion, deferGroups: true)
                    if root = rootsByKey[key]?
                        root.options.each do |option|
                            if !option.active && dependencyInformation.optionExist(option.name)
                                dependencyInformation.disableOption(option.name)
                            end
                        end
                    end

                    if progress && dependencyInformation.isValid
                        progress.checked(key: key)
                    end

                    if dependencyInformation.isValid
                        optionPlan.apply(key, dependencyInformation, dependency)
                        review = @securityAssessment
                        if @planningSoftware && !dependencyInformation.uniqueDependencies.empty?
                            selectAllowedProvider(software: dependencyInformation)
                        end

                        if review && !dependencyInformation.uniqueDependencies.empty?
                            review.chooseProvider(software: dependencyInformation)
                        end
                    end

                    installed = softwareIsInstalled(dependencyInformation)

                    if !installed || installed && allowRebuild  && softwareIsRequestedSoftware(dependencyInformation) && !dependencyInformation.passEnabled || allowDeepSearch || rootKeys.includes?(key)

                        if !dependencyInformation.isValid

                            invalidDependencies.push(Software::Information.new(port: dependency.port, name: dependency.name, version: dependency.requiredVersion))

                        end

                        if dependencyHash.has_key?(key)

                            hashOptions = dependencyHash[key].toSoftwareDependency.options.uniq
                            dependencyOptions = dependency.options.uniq.reject { |name| optionPlan.grouped(key, name) }

                            differentOptions = !((hashOptions - dependencyOptions | dependencyOptions - hashOptions).empty?)

                            needToEnableNewOnes = (dependencyOptions.any? { |option| !hashOptions.includes?(option)})

                            if differentOptions && needToEnableNewOnes

                                dependencyOptions.each do |option|
                                    playCalculationAnimation

                                    dependencyHash[key].enableOption(option)
                                end

                                providerConflict ||= bindBuildProviders(dependencyHash[key])
                                nextDependencies.concat(dependencyHash[key].dependencies(allowDeepSearch, includeInstalled: checkPackageChoices))
                            end

                        else
                            dependencyHash[key] = dependencyInformation

                            providerConflict ||= bindBuildProviders(dependencyHash[key])
                            nextDependencies.concat(dependencyHash[key].dependencies(allowDeepSearch, includeInstalled: checkPackageChoices))
                        end

                    end

                end

                currentDependencies, nextDependencies = nextDependencies, currentDependencies
                nextDependencies.clear

            end

            review = @securityAssessment
            if progress && review
                progress.securityCheck(plan: dependencyHash.values, review: review)
            end

            return {dependencyHash, invalidDependencies, providerConflict}
        end

        private def bindBuildProviders(software : Software::Information) : String?
            return nil unless @planningSoftware
            resolveBuildEnvironment(software)
            return nil
        rescue conflict : Core::BuildEnvironment::Conflict
            return conflict.message
        end

        # Report missing dependencies only for the final choices.
        private def validateDependencies(dependencyHash : Hash(String, Software::Information),
                                         invalidDependencies : Array(Software::Information),
                                         allowSkipUnavailable : Bool, checkPackageChoices : Bool)
            if !invalidDependencies.empty?

                invalidDependencies.each do |invalidDependency|
                    playCalculationAnimation
                    if @planningSoftware
                        original = getAvailableSoftware(invalidDependency.fullName).greatestVersion(invalidDependency.version)
                        if !original.version.empty? && blocked?(original)
                            return rejectPackageChoice(Default::PreferenceText::Blocked % original.fullVersionName, allowSkipUnavailable)
                        end
                    end

                    dependencyHash.values.each do |neededSoftware|
                        playCalculationAnimation

                        neededSoftware.dependencies(allowDeepSearch: true).each do |dependency|
                            playCalculationAnimation

                            if dependency.fullName == invalidDependency.fullName && dependency.requiredVersion == invalidDependency.version
                                reportMissingDependency(missingDependency: invalidDependency, relatedSoftware: neededSoftware)
                            end

                        end

                    end

                end

                if allowSkipUnavailable

                    return Hash(String, Software::Information).new

                else

                    @unavailableDependencySignals.each do |softwares|
                        cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        ISM::Core::Notification.unavailableDependency(softwares[0],softwares[1])
                        exitProgram(code: ISM::Core::ExitCode::DependencyResolutionFailure)
                    end

                end

            end

            if checkPackageChoices
                conflict = findProviderConflict(dependencyHash.values)

                if conflict
                    return rejectPackageChoice(conflict, allowSkipUnavailable)
                end
            end

            return dependencyHash

        end

        # A consumer outside the plan can still require one of the selected options.
        # Example: keep Pip for 3.12 when an installed Ply requires it and another needs 3.13.
        private def preserveInstalledOptions(plan : Hash(String, Software::Information), optionPlan : PackageChoices::OptionPlan)
            if optionPlan.groups.empty?
                return
            end

            retiring = @versionReplacements.values.to_set
            names = optionPlan.names

            @installedSoftwares.each do |software|
                if plan.has_key?(software.hiddenName) || retiring.includes?(software.fullVersionName)
                    next
                end

                software.installedChoiceDependencies.each do |dependency|
                    if dependency.options.empty? || !names.includes?(dependency.fullName)
                        next
                    end

                    key = dependency.hiddenName
                    requested = optionPlan.requests[key]?

                    if requested
                        requested.concat(dependency.options)
                    end
                end
            end
        end

        # Checks the proposed inventory using provider groups declared by package metadata.
        # Example: a systemd install conflicts with an installed OpenRC in its group.
        private def findProviderConflict(plan : Array(Software::Information)) : String?
            planned = plan.map { |software| software.fullName.downcase }.to_set
            present = @installedSoftwares.map { |software| software.fullName.downcase }.to_set
            present.concat(planned)
            groups = Array(Tuple(String, Array(String))).new

            (@components + plan + @installedSoftwares).each do |software|
                owner = software.fullName.downcase

                software.uniqueDependencies.each do |group|
                    groups << {owner, group.map(&.downcase).uniq}
                end
            end

            return PackageChoices.providerConflict(groups.uniq, present, planned)
        end

        # Reports a rejected install plan or returns an empty result to an update probe.
        # Example: an update blocked by an installed provider is skipped by the update scan.
        private def rejectPackageChoice(conflict : String, allowSkipUnavailable : Bool) : Hash(String, Software::Information)
            if allowSkipUnavailable
                return Hash(String, Software::Information).new
            end

            cleanCalculationAnimation
            ISM::Core::Notification.calculationDone
            Core::Notification.packageChoiceConflict(conflict: conflict)
            exitProgram(code: ISM::Core::ExitCode::DependencyConflict)
        end

        def getDependencyTree(software : Software::Information, softwareList : Hash(String, Software::Information), calculatedDependencies = Hash(String, Array(Software::Information)).new) : Array(Software::Information)

            dependencies = Hash(String, Software::Information).new

            # Keep the requested version and pass first, even when another tree is cached.
            root = softwareList[software.hiddenName]? || software
            dependencies[root.hiddenName] = root
            currentDependencies = root.dependencies(includeInstalled: true)
            nextDependencies = Array(Software::Dependency).new

            until currentDependencies.empty?
                playCalculationAnimation

                currentDependencies.each do |dependency|
                    playCalculationAnimation
                    key = dependency.hiddenName

                    if dependencies.has_key?(key)
                        next
                    end

                    # Completed passes can still be listed by the recipe. They have no
                    # work in this plan and must never count as another copy of the root.
                    plannedSoftware = softwareList[key]?
                    if !plannedSoftware
                        next
                    end

                    previousTree = calculatedDependencies[key]?
                    if previousTree
                        previousTree.each do |prerequisite|
                            playCalculationAnimation
                            dependencies[prerequisite.hiddenName] = prerequisite
                        end
                    else
                        dependencies[key] = plannedSoftware
                        nextDependencies.concat(plannedSoftware.dependencies(includeInstalled: true))
                    end
                end

                currentDependencies, nextDependencies = nextDependencies, currentDependencies
                nextDependencies.clear
            end

            return dependencies.values

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getDependencyTree",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def getDependencyTable(softwareList : Hash(String, Software::Information)) : Hash(String, Array(Software::Information))

            calculatedDependencies = Hash(String, Array(Software::Information)).new

            progress = @softwareCalculation

            softwareList.each_value.with_index do |software, index|
                if progress
                    progress.buildTree(software: software, remaining: softwareList.size - index - 1, planned: softwareList.size)
                else
                    playCalculationAnimation
                end

                calculatedDependencies[software.hiddenName] = getDependencyTree(software, softwareList, calculatedDependencies)

                software.dependencies.each do |dependency|
                    playCalculationAnimation

                    dependencyInformation = dependency.information

                    if !softwareIsInstalled(dependencyInformation)
                        calculatedDependencies[dependency.hiddenName] = getDependencyTree(dependencyInformation, softwareList, calculatedDependencies)
                    end
                end
                if progress
                    progress.treeBuilt
                end
            end

            if progress
                progress.orderPlan(planned: softwareList.size)
            end

            keys = calculatedDependencies.keys
            membership = calculatedDependencies.transform_values { |tree| tree.map { |entry| entry.hiddenName }.to_set }
            keyToDelete = Array(String).new

            keys.each do |key1|
                playCalculationAnimation

                keys.each do |key2|
                    playCalculationAnimation

                    if key1 != key2

                        if membership[key1].includes?(key2) && membership[key2].includes?(key1)

                            #Codependency case
                            if softwaresAreCodependent(calculatedDependencies[key1][0], calculatedDependencies[key2][0])
                                #For both entry:
                                #-------------------
                                #If it's related to an optional codependency:
                                #   Clone and delete codependencies from clone list with different name (ex: name-codependency) (disable options if it relative to the options)
                                if !key1.includes?("-#{Default::CodependencyExtensionText}") && !key2.includes?("-#{Default::CodependencyExtensionText}") && !calculatedDependencies.has_key?("#{key1}-#{Default::CodependencyExtensionText}") && !calculatedDependencies.has_key?("#{key2}-#{Default::CodependencyExtensionText}")

                                    #RELATED TO OPTION OR DIRECT DEPENDENCY ?
                                    key1HaveOptionalCodependency = calculatedDependencies[key1][0].option(calculatedDependencies[key2][0].name)
                                    key2HaveOptionalCodependency = calculatedDependencies[key2][0].option(calculatedDependencies[key1][0].name)

                                    #--------------------------------------------------------------------
                                    if key1HaveOptionalCodependency
                                        calculatedDependencies["#{key1}-#{Default::CodependencyExtensionText}"] = calculatedDependencies[key1].clone

                                        calculatedDependencies["#{key1}-#{Default::CodependencyExtensionText}"].each do |dependency|
                                            playCalculationAnimation

                                            if dependency.hiddenName == key2
                                                calculatedDependencies[key1].delete(dependency)
                                                membership[key1] = calculatedDependencies[key1].map { |entry| entry.hiddenName }.to_set
                                            end
                                        end

                                        calculatedDependencies["#{key1}-#{Default::CodependencyExtensionText}"][0].options.each do |option|
                                            playCalculationAnimation

                                            option.dependencies.each do |dependency|
                                                if dependency.hiddenName == key2
                                                    calculatedDependencies[key1][0].disableOption(option.name)

                                                    if softwareIsInstalled(calculatedDependencies[key1][0])
                                                        keyToDelete.push(key1)
                                                    end
                                                end
                                            end
                                        end

                                    end
                                    #--------------------------------------------------------------------

                                    #--------------------------------------------------------------------
                                    if key2HaveOptionalCodependency

                                        calculatedDependencies["#{key2}-#{Default::CodependencyExtensionText}"] = calculatedDependencies[key2].clone

                                        calculatedDependencies["#{key2}-#{Default::CodependencyExtensionText}"].each do |dependency|
                                            playCalculationAnimation

                                            if dependency.hiddenName == key1
                                                calculatedDependencies[key2].delete(dependency)
                                                membership[key2] = calculatedDependencies[key2].map { |entry| entry.hiddenName }.to_set
                                            end
                                        end

                                        calculatedDependencies["#{key2}-#{Default::CodependencyExtensionText}"][0].options.each do |option|
                                            playCalculationAnimation

                                            option.dependencies.each do |dependency|
                                                if dependency.hiddenName == key1
                                                    calculatedDependencies[key2][0].disableOption(option.name)

                                                    if softwareIsInstalled(calculatedDependencies[key2][0])
                                                        keyToDelete.push(key2)
                                                    end
                                                end
                                            end
                                        end

                                    end
                                    #--------------------------------------------------------------------

                                end

                            #Inextricable dependency case
                            else
                                cleanCalculationAnimation
                                ISM::Core::Notification.calculationDone
                                ISM::Core::Notification.inextricableDependencies([calculatedDependencies[key1],calculatedDependencies[key2]])
                                exitProgram(code: ISM::Core::ExitCode::CircularDependency)
                            end

                        end
                    end
                end
            end

            keyToDelete.uniq!

            keyToDelete.each do |key|
                calculatedDependencies.delete(key)
            end

            return calculatedDependencies

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getDependencyTable",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Preserve the existing order for independent software. A smaller tree
        # alone cannot guarantee that every required version and pass is ready.
        def getSortedDependencies(dependencyTable : Hash(String, Array(Software::Information))) : Array(Software::Information)
            remaining = dependencyTable.keys.sort_by { |key| dependencyTable[key].size }
            pending = remaining.to_set
            ordered = Array(Software::Information).new

            until remaining.empty?
                deferred = Array(String).new
                remaining.each do |key|
                    playCalculationAnimation
                    tree = dependencyTable[key]
                    if waitingForPrerequisite(key: key, tree: tree, pending: pending)
                        deferred << key
                    else
                        ordered << tree.first
                        pending.delete(key)
                    end
                end

                # Stop if no remaining entry can be installed safely.
                if deferred.size == remaining.size
                    cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone
                    ISM::Core::Notification.inextricableDependencies(deferred.map { |key| dependencyTable[key] })
                    exitProgram(code: ISM::Core::ExitCode::CircularDependency)
                end

                remaining = deferred
            end

            return ordered

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getSortedDependencies",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # The tree includes its own root. Only other entries in this plan can block it.
        private def waitingForPrerequisite(key : String, tree : Array(Software::Information), pending : Set(String)) : Bool
            return tree.any? do |prerequisite|
                identity = prerequisite.hiddenName
                identity != key && pending.includes?(identity)
            end
        end

        def getNeededSoftwares : Array(Software::Information)
            puts
            @softwareCalculation = Core::SoftwareCalculationOutput.new(initialRequests: @requestedSoftwares.size, terminalOutput: @calculationTerminal)
            roots = @requestedSoftwares.dup
            @planMetadata = Hash(String, Software::Information).new
            graph = Software::DependencyGraph::Plan.new(roots: roots)
            @dependencySelector = ->graph.select(Software::Dependency, AvailableSoftware)
            softwareHash = getRequiredDependencies(roots, allowRebuild: true)
            installed = completedInstalledSoftwares.reject(&.passEnabled)
            installedByName = installed.group_by(&.fullName)
            reverseLinks = nil

            if softwareHash.values.any? { |software| !software.passEnabled && installedByName.has_key?(software.fullName) }
                progress = @softwareCalculation
                if progress
                    progress.checkLibraries(planned: softwareHash.size)
                end

                reverseLinks = ISM::Core::LibraryDependencies.new(root: @settings.rootPath, installed: installed).reverseDependencies
                includePythonConsumers(softwareHash.values, installed, reverseLinks)

                loop do
                    rebuilds, _ = libraryRebuildPlan(plan: softwareHash.values, installedByName: installedByName, reverseLinks: reverseLinks)
                    break if rebuilds.empty?

                    roots.concat(rebuilds)
                    softwareHash = getRequiredDependencies(roots, allowRebuild: true)
                end
            end

            progress = @softwareCalculation
            if progress
                progress.request(port: "", software: "", pass: "", pending: 0, planned: softwareHash.size, phase: Core::BuildEnvironment::Default::Phase)
            end
            softwareHash.each_value do |software|
                resolveBuildEnvironment(software) if @planningSoftware
            end
            order = getSortedDependencies(getDependencyTable(softwareHash))
            if reverseLinks
                _, edges = libraryRebuildPlan(plan: order, installedByName: installedByName, reverseLinks: reverseLinks)
                return orderLinkedRebuilds(plan: order, libraryEdges: edges)
            end
            return order

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getNeededSoftwares",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            ensure
                @dependencySelector = nil
                @planMetadata = nil
                graph.try { |plan| plan.close }
                stopSoftwareCalculation
        end

        # Pure Python files have no ELF link. Rebuild their owners when a replacement
        # moves the private prefix, for example from Python 3.12.7 to 3.12.8.
        private def includePythonConsumers(plan : Array(Software::Information), installed : Array(Software::Information),
                                           links : Hash(String, Array(Software::Information)))
            plan.each do |incoming|
                if incoming.passEnabled || incoming.fullName != PythonDependency::Default::PackageFullName
                    next
                end

                previous = @versionReplacements[incoming.fullVersionName]?
                provider = installed.find { |entry| entry.fullVersionName == previous }

                if !provider
                    next
                end

                prefix = "#{(PythonDependency::Default::PrivatePrefixFormat % {provider.version})}#{File::SEPARATOR_STRING}"
                consumers = links[provider.fullVersionName] ||= Array(Software::Information).new

                installed.each do |consumer|
                    if consumer.optionGroups.empty? || !consumer.installedFiles.any? { |file| file.path.starts_with?(prefix) }
                        next
                    end

                    if consumer.installedChoiceDependencies.any? { |dependency| dependency.fullName == incoming.fullName }
                        consumers << consumer
                    end
                end
            end
        end

        # Follows ELF links from owners being updated to their installed consumers.
        private def libraryRebuildPlan(plan : Array(ISM::Software::Information),
                                       installedByName : Hash(String, Array(ISM::Software::Information)),
                                       reverseLinks : Hash(String, Array(ISM::Software::Information))) : Tuple(Array(ISM::Software::Information), Set(Tuple(String, String)))
            pending = plan.reject(&.passEnabled)
            queued = pending.map(&.fullVersionName).to_set
            retiring = @versionReplacements.values.to_set
            rebuilds = [] of ISM::Software::Information
            edges = Set(Tuple(String, String)).new
            index = 0

            while index < pending.size
                incoming = pending[index]
                index += 1
                if previous = installedByName[incoming.fullName]?
                    incomingVersion = SemanticVersion.parse(incoming.version)
                    previous.each do |provider|
                        selected = @versionReplacements[incoming.fullVersionName]?
                        if selected && provider.fullVersionName != selected
                            next
                        end

                        if !selected && SemanticVersion.parse(provider.version) > incomingVersion
                            next
                        end

                        if consumers = reverseLinks[provider.fullVersionName]?
                            consumers.each do |consumer|
                                if consumer.fullVersionName == incoming.fullVersionName || retiring.includes?(consumer.fullVersionName)
                                    next
                                end
                                next unless acceptsUpdatedLibrary?(consumer: consumer, previous: provider, incoming: incoming)

                                edges << {incoming.fullVersionName, consumer.fullVersionName}
                                if queued.add?(consumer.fullVersionName)
                                    rebuilds << consumer
                                    pending << consumer
                                end
                            end
                        end
                    end
                end
            end

            return {rebuilds, edges}
        end

        # Honour an existing version constraint without requiring a declaration to discover an ELF link.
        private def acceptsUpdatedLibrary?(consumer : ISM::Software::Information, previous : ISM::Software::Information,
                                           incoming : ISM::Software::Information) : Bool
            requirements = consumer.installedChoiceDependencies.select { |dependency| dependency.fullName == incoming.fullName }
            return true if requirements.empty?

            identity = incoming.fullName.downcase
            previousInventory = {identity => [previous]}
            incomingInventory = {identity => [incoming]}
            applicable = requirements.select do |dependency|
                !installedRemovalMatches(dependency: dependency, inventory: previousInventory).empty?
            end

            if applicable.empty?
                applicable = requirements
            end

            return applicable.all? do |dependency|
                !installedRemovalMatches(dependency: dependency, inventory: incomingInventory).empty?
            end
        end

        # Keeps declared dependencies in the ordering alongside links found in installed objects.
        private def orderLinkedRebuilds(plan : Array(ISM::Software::Information),
                                        libraryEdges : Set(Tuple(String, String))) : Array(ISM::Software::Information)
            return plan if libraryEdges.empty? || plan.map(&.fullVersionName).uniq.size != plan.size

            inventory = plan.group_by { |software| software.fullName.downcase }
            byIdentity = plan.to_h { |software| {software.fullVersionName, software} }
            after = Hash(String, Set(String)).new { |hash, key| hash[key] = Set(String).new }
            before = Hash(String, Set(String)).new { |hash, key| hash[key] = Set(String).new }

            plan.each do |consumer|
                consumer.installedChoiceDependencies.each do |dependency|
                    installedRemovalMatches(dependency: dependency, inventory: inventory).each do |provider|
                        libraryEdges << {provider.fullVersionName, consumer.fullVersionName}
                    end
                end
            end

            libraryEdges.each do |(provider, consumer)|
                if provider != consumer && byIdentity.has_key?(provider) && byIdentity.has_key?(consumer)
                    after[provider] << consumer
                    before[consumer] << provider
                end
            end

            ready = plan.select { |software| before[software.fullVersionName].empty? }.map(&.fullVersionName)
            emitted = Set(String).new
            ordered = [] of ISM::Software::Information
            index = 0
            while index < ready.size
                provider = ready[index]
                index += 1
                emitted << provider
                ordered << byIdentity[provider]
                after[provider].each do |consumer|
                    before[consumer].delete(provider)
                    ready << consumer if before[consumer].empty?
                end
            end

            # The existing solver handles recipe codependencies. Keep its order for any ELF cycle.
            return ordered + plan.reject { |software| emitted.includes?(software.fullVersionName) }
        end

        # Resolves removal arguments against installed records, including retired recipes.
        # Example: Tool selects Tool 1.0 when it is the only installed version.
        def getExplicitUninstallPlan(requests : Array(String)) : Array(Software::Information)
            selected = requests.map do |request|
                name = request.downcase
                matches = @installedSoftwares.select do |software|
                    [software.name, software.fullName, software.versionName, software.fullVersionName].any? do |identifier|
                        identifier.downcase == name
                    end
                end

                if matches.empty?
                    raise ArgumentError.new(Default::InstalledRemovalNoMatch % {request})
                end

                if matches.size > 1
                    names = matches.map { |software| software.fullVersionName }.sort.join(", ")
                    raise ArgumentError.new(Default::InstalledRemovalAmbiguous % {request, names})
                end

                matches.first
            end

            selected = selected.uniq { |software| software.fullVersionName }
            validateExplicitRemoval(selected: selected)
            return selected
        end

        # Blocks removals that would break a currently satisfied installed dependency.
        private def validateExplicitRemoval(selected : Array(Software::Information))
            removed = selected.map { |software| software.fullVersionName }.to_set
            components = configuredRemovalComponents
            inventory = installedRemovalInventory(components: components)
            componentNames = components.map { |root| root.fullVersionName }.to_set

            selected.each do |software|
                if componentNames.includes?(software.fullVersionName)
                    raise ArgumentError.new(Default::InstalledRemovalConfiguredComponent % {software.fullVersionName})
                end
            end

            (@installedSoftwares + components).each do |software|
                if removed.includes?(software.fullVersionName)
                    next
                end

                software.installedChoiceDependencies.each do |dependency|
                    matches = installedRemovalMatches(dependency: dependency, inventory: inventory)

                    if !matches.empty? && matches.all? { |entry| removed.includes?(entry.fullVersionName) }
                        raise ArgumentError.new(Default::InstalledRemovalRequired % {software.fullVersionName, "#{dependency.fullName}#{dependency.versionDescriptor}"})
                    end
                end
            end
        end

        # Keeps the installed graph reachable from favourites and configured components.
        # Example: an installed 1.0 library remains protected even when the ports offer 2.0.
        def getUnneededSoftwares : Array(Software::Information)
            unless @pendingSoftwareInstallations.empty?
                raise ArgumentError.new(FavouriteGroup::Default::PendingCleanup)
            end
            byVersion = @installedSoftwares.to_h { |software| {software.fullVersionName, software} }
            pending = configuredRemovalComponents
            inventory = installedRemovalInventory(components: pending)

            @favouriteGroups.each do |group|
                group.softwares.each do |name|
                    software = byVersion[name]?

                    if !software
                        raise ArgumentError.new(Default::InstalledRemovalMissingFavourite % {name})
                    end

                    pending << software
                end
            end

            if pending.empty? && !@installedSoftwares.empty?
                raise ArgumentError.new(Default::InstalledRemovalNoRoots)
            end

            protectedVersions = Set(String).new

            until pending.empty?
                playCalculationAnimation
                software = pending.pop

                if !protectedVersions.add?(software.fullVersionName)
                    next
                end

                missingChoices = software.getMissingSelectedDependencies
                if !missingChoices.empty?
                    raise ArgumentError.new(Default::InstalledRemovalMissingChoice % {software.fullVersionName, missingChoices.first.join(" / ")})
                end

                software.installedChoiceDependencies.each do |dependency|
                    matches = installedRemovalMatches(dependency: dependency, inventory: inventory)

                    if matches.empty?
                        raise ArgumentError.new(Default::InstalledRemovalMissingDependency % {software.fullVersionName, "#{dependency.fullName}#{dependency.versionDescriptor}"})
                    end

                    pending.concat(matches)
                end
            end

            return @installedSoftwares.reject { |software| protectedVersions.includes?(software.fullVersionName) }
        end

        # Includes configured system components as roots even when they have no installed file record.
        private def configuredRemovalComponents : Array(Software::Information)
            return @components.select { |component| component.isConfigured }
        end

        # Uses installed records first when a configured component also has an installation record.
        private def installedRemovalInventory(components : Array(Software::Information)) : Hash(String, Array(Software::Information))
            inventory = (@installedSoftwares + components).uniq { |software| software.fullVersionName }
            return inventory.group_by { |software| software.fullName.downcase }
        end

        # Checks saved version constraints, options and bootstrap passes against installed records only.
        private def installedRemovalMatches(dependency : Software::Dependency, inventory : Hash(String, Array(Software::Information))) : Array(Software::Information)
            versions = inventory.fetch(dependency.fullName.downcase, [] of Software::Information)
            if !dependency.providerVersion.empty?
                versions = versions.select { |software| software.version == dependency.providerVersion }
            end
            requirement = dependency.versionDescriptor.lchop('=')

            if requirement.includes?('<') || requirement.includes?('>')
                available = AvailableSoftware.new(port: dependency.port, name: dependency.name, versions: versions)
                versions = available.getVersionsByCondition(condition: requirement)
            elsif !requirement.empty?
                versions = versions.select { |software| software.version == requirement }
            end

            return versions.select { |software| installedRemovalOptionsMatch?(software: software, dependency: dependency) }
        end

        # A completed build can satisfy a bootstrap pass, while an incomplete pass cannot replace a completed build.
        private def installedRemovalOptionsMatch?(software : Software::Information, dependency : Software::Dependency) : Bool
            if dependency.passEnabled
                if !software.passEnabled
                    return true
                end

                requiredPass = dependency.getEnabledPass.lchop("Pass").to_i
                return software.getEnabledPassNumber >= requiredPass
            end

            return !software.passEnabled && dependency.options.all? { |name| software.option(name) }
        end

        # Offer replacement only for a direct request. Dependencies and multiple requested releases coexist.
        # Example: update targets the most recent installed version, retaining older parallel releases.
        def planVersionChanges(automatic : Bool)
            @versionReplacements.clear
            installed = completedInstalledSoftwares.reject { |entry| entry.passEnabled }.group_by { |entry| entry.fullName }

            @requestedSoftwares.group_by { |entry| entry.fullName }.each do |name, requests|
                versions = installed[name]?
                incoming = requests.first
                previousRequest = @pendingReplacements[incoming.fullVersionName]?
                if previousRequest
                    @versionReplacements[incoming.fullVersionName] = previousRequest
                    next
                end

                if automatic && versions && requests.size > 1
                    # An additional patch rebuild must not turn the upgrade into a parallel installation.
                    previous = versions.max_by { |entry| SemanticVersion.parse(entry.version) }
                    requests.each do |request|
                        if SemanticVersion.parse(request.version) > SemanticVersion.parse(previous.version)
                            @versionReplacements[request.fullVersionName] = previous.fullVersionName
                        end
                    end
                    next
                end

                if !versions || requests.size > 1 || incoming.passEnabled || versions.any? { |entry| entry.version == incoming.version }
                    next
                end

                versions = versions.sort_by { |entry| SemanticVersion.parse(entry.version) }.reverse
                if automatic
                    previous = versions.first
                    if SemanticVersion.parse(previous.version) >= SemanticVersion.parse(incoming.version)
                        next
                    end
                else
                    Core::Notification.versionChoice(incoming: incoming, versions: versions)
                    answer = gets
                    choice = answer.try { |line| line.strip.to_i? }

                    if !choice || choice < 1 || choice > versions.size + 1
                        raise ArgumentError.new(Default::InvalidVersionSelection)
                    end

                    if choice == versions.size + 1
                        next
                    end

                    previous = versions[choice - 1]
                end

                @versionReplacements[incoming.fullVersionName] = previous.fullVersionName
            end
        end

        # Validate the projected inventory before confirmation, including retained components.
        # Example: a dependency pinned to 1.0 prevents replacing its only provider with 2.0.
        def validateVersionChanges(plan : Array(Software::Information))
            plan.each do |entry|
                previous = @pendingReplacements[entry.fullVersionName]?
                if previous && !entry.passEnabled
                    @versionReplacements[entry.fullVersionName] = previous
                end
            end

            incoming = plan.reject { |entry| entry.passEnabled }.uniq { |entry| entry.fullVersionName }
            installedNames = completedInstalledSoftwares.reject { |entry| entry.passEnabled }.map { |entry| entry.fullVersionName }.to_set
            changes = incoming.select do |entry|
                @versionReplacements.has_key?(entry.fullVersionName) || installedNames.includes?(entry.fullVersionName)
            end

            if changes.empty? && @versionReplacements.empty?
                return
            end

            identities = incoming.map { |entry| entry.fullVersionName }.to_set
            removed = @versionReplacements.values.to_set
            components = configuredRemovalComponents

            @versionReplacements.each do |target, previous|
                if !identities.includes?(target) || !installedNames.includes?(previous) || identities.includes?(previous) ||
                    components.any? { |entry| entry.fullVersionName == previous }
                    raise ArgumentError.new(Default::InvalidReplacement % {previous, target})
                end
            end

            installed = completedInstalledSoftwares + components
            retained = installed.reject { |entry| removed.includes?(entry.fullVersionName) || identities.includes?(entry.fullVersionName) }
            original = installed.group_by { |entry| entry.fullName.downcase }
            projected = (retained + incoming).group_by { |entry| entry.fullName.downcase }
            changedNames = changes.map { |entry| entry.fullName.downcase }.to_set

            (retained + incoming).each do |consumer|
                consumer.installedChoiceDependencies.each do |dependency|
                    if !changedNames.includes?(dependency.fullName.downcase)
                        next
                    end

                    if installedRemovalMatches(dependency: dependency, inventory: projected).empty?
                        if identities.includes?(consumer.fullVersionName) || !installedRemovalMatches(dependency: dependency, inventory: original).empty?
                            raise ArgumentError.new(Default::InstalledRemovalRequired % {consumer.fullVersionName, ("#{dependency.fullName} #{dependency.versionDescriptor}").strip})
                        end
                    end
                end
            end
        end

        def getSoftwaresToUpdate : Array(Software::Information)
            softwareToUpdate = Array(Software::Information).new
            skippedUpdates = false

            # Consider a version upgrade only for the most recent installed release.
            # Check every retained release against its own installed patch sequence.
            catalogue = @softwares.to_h { |entry| {entry.fullName, entry} }
            installedVersions = completedInstalledSoftwares.reject { |entry| entry.passEnabled }

            installedVersions.group_by { |entry| entry.fullName }.each do |name, releases|
                available = catalogue[name]?
                if !available
                    next
                end

                available = permitted(available)
                if available.versions.empty?
                    next
                end

                latest = releases.max_by { |entry| SemanticVersion.parse(entry.version) }
                greatest = available.greatestVersion
                review = @securityAssessment
                if review
                    greatest = review.prefer(available: available, selected: greatest, minimum: SemanticVersion.parse(latest.version))
                end
                upgrading = false

                if SemanticVersion.parse(latest.version) < SemanticVersion.parse(greatest.version) && !softwareIsInstalled(greatest)
                    if getRequiredDependencies([greatest], allowSkipUnavailable: true).empty?
                        skippedUpdates = true
                    else
                        upgrading = true
                        softwareToUpdate << greatest
                    end
                end

                releases.each do |installed|
                    playCalculationAnimation
                    if upgrading && installed.version == latest.version
                        next
                    end

                    version = available.versions.find { |entry| entry.version == installed.version }
                    if version
                        records = PatchInformation.plan(software: version).map { |entry| entry.record }
                        if records != installed.appliedPatches || buildChanged?(installed: installed)
                            softwareToUpdate << version
                        end
                    end
                end
            end

            cleanCalculationAnimation
            ISM::Core::Notification.calculationDone

            if skippedUpdates
                ISM::Core::Notification.skippedUpdates

                #Remove duplicate skipped updates
                @unavailableDependencySignals.uniq! { |entry| [entry[0].fullVersionName,entry[1].fullVersionName]}

                #Show all skipped updates
                @unavailableDependencySignals.each do |signal|
                    ISM::Core::Notification.unavailableDependency(signal[0], signal[1], allowTitle: false)
                end

            end

            puts

            return softwareToUpdate.uniq { |entry| entry.fullVersionName }

            rescue exception
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "getSoftwaresToUpdate",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

    end

end
