module ISM
    class CommandLine

        private def exclusionVersions(software : Software::Information)
            return getAvailableSoftware(software.fullName).versions.select do |item|
                software.version.empty? || software.version == item.version
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def mandatoryNames(versions : Array(Software::Information)) : Array(String)
            return versions.flat_map do |item|
                item.recipeDependencies.map(&.fullName).reject { |name| item.dependencyIsUnique(name) }
            end.uniq
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Resolve against the consumer's declarations, including a provider missing from the catalogue.
        def changeDependencyExclusion(request : String, dependency : String, exclude : Bool)
            software = preferenceTarget(request: request, removing: !exclude, excluded: true)
            name = software.version.empty? ? software.fullName : software.fullVersionName

            settings = localPreferences(software)
            entries = settings.excludedDependencies
            versions = exclusionVersions(software)
            candidates = exclude ? mandatoryNames(versions) : entries

            matches = candidates.select do |entry|
                {entry.downcase, entry.partition(':').last.downcase}.includes?(dependency.downcase)
            end

            if matches.empty?
                message = exclude ? Default::DependencyExclusion::Missing % {dependency.inspect, name} : Default::DependencyExclusion::NotExcluded % dependency.inspect
                raise ArgumentError.new(message)
            end
            if matches.size > 1
                raise ArgumentError.new(Default::DependencyExclusion::Ambiguous % dependency.inspect)
            end

            entry = matches.first

            if exclude
                if entries.includes?(entry)
                    puts Default::DependencyExclusion::AlreadyExcluded % entry
                    return
                end
                puts (Default::DependencyExclusion::Warning % {entry, name}).colorize(Core::Colour::Default::Amber)
                if versions.any? { |version| localRequirements(version).any? { |rule| Software::Settings.parseAdditionalDependency(rule).fullName == entry } }
                    puts (Default::DependencyExclusion::Local % entry).colorize(Core::Colour::Default::Amber)
                end
                entries << entry
            else
                entries.delete(entry)
            end
            savePreferences(software: software, settings: settings)
            status = Core::Interface::Default::Restored

            if exclude
                status = Core::Interface::Default::Ignored
            end

            Core::Interface.result(title: Core::Interface::Default::Excluded, label: Core::Interface::Default::Dependency, value: entry,
                                   status: status, negative: exclude,
                                   software: Core::Interface.softwareLabel(software: software))
            if !exclude && versions.any? { |version| excludedRequirements(version).includes?(entry) }
                puts (Default::DependencyExclusion::StillExcluded % entry).colorize(Core::Colour::Default::Amber)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showExcludedDependencies(request : String)
            software = preferenceTarget(request: request, removing: true, excluded: true)
            name = software.version.empty? ? software.fullName : software.fullVersionName

            scopes = preferenceTargets(blocked: false, excluded: true).select do |item|
                item.fullName == software.fullName && (software.version.empty? || item.version.empty? || item.version == software.version)
            end

            Core::Display.heading(text: Core::Interface::Default::Excluded)
            Core::Interface.field(label: Core::Interface::Default::Software, value: Core::Interface.softwareLabel(software: software))

            if scopes.empty?
                Core::Interface.emptyMessage(text: Default::DependencyExclusion::Empty, indent: 6)
                return
            end
            scopes.sort_by(&.version).each do |scope|
                title = scope.version.empty? ? Default::DependencyExclusion::General : scope.version

                available = mandatoryNames(exclusionVersions(scope.version.empty? ? software : scope))

                localPreferences(scope).excludedDependencies.sort.each do |entry|
                    suffix = available.includes?(entry) ? "" : Default::DependencyExclusion::Inactive
                    Core::Display.field(label: title, value: entry + suffix, colour: Core::Colour::Default::SoftRed)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
