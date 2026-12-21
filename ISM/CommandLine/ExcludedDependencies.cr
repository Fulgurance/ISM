module ISM

    class CommandLine

        module Default::DependencyExclusion

            Missing = "%s is not a mandatory dependency of %s. Check the port, version and enabled options."
            NotExcluded = "%s is not excluded in this scope. Check showexcludeddependencies for the saved scope."
            Ambiguous = "Several dependencies match %s. Use the full @Port:Software name."
            AlreadyExcluded = "%s is already excluded in this scope."
            Warning = "Warning! Excluding %s from %s can cause build or runtime failures."
            Local = "A local addition also requires %s. Review showadditionaldependencies."
            Empty = "No excluded dependencies for %s."
            Heading = "Excluded dependencies for %s"
            General = "All versions"
            Inactive = " (no matching mandatory declaration)"
            StillExcluded = "Another scope still excludes %s. Check showexcludeddependencies."

        end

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
            if scopes.empty?
                puts Default::DependencyExclusion::Empty % name
                return
            end
            Core::Notification.runningProcess(Default::DependencyExclusion::Heading % name.colorize(Core::Colour::Default::Green))
            scopes.sort_by(&.version).each do |scope|
                title = scope.version.empty? ? Default::DependencyExclusion::General : scope.version
                puts "    #{title.colorize(Core::Colour::Default::SoftwareVersion)}"
                available = mandatoryNames(exclusionVersions(scope.version.empty? ? software : scope))

                localPreferences(scope).excludedDependencies.sort.each do |entry|
                    suffix = available.includes?(entry) ? "" : Default::DependencyExclusion::Inactive
                    puts "        #{entry.colorize(Core::Colour::Default::Green)}#{suffix}"
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
