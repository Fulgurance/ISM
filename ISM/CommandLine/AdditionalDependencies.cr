module ISM

    class CommandLine

        module Default::AdditionalDependency

            SelfReference = "Software cannot depend on itself."
            Unavailable = "No matching software version with the requested options is available for %s."
            Missing = "No matching local dependency in this scope. Use showadditionaldependencies to check its name and scope."
            Ambiguous = "Multiple local dependencies match. Specify the full descriptor shown by showadditionaldependencies."
            Duplicate = "This local dependency is already set for %s."
            Unique = "Select %s with selectdependency because it belongs to a provider choice."
            Empty = "No additional dependencies for %s."
            General = "All versions"
            Supplied = " (also declared by the port)"
            Heading = "Additional dependencies for %s"

        end

        private def dependencyDescriptor(request : String, consumer : Software::Information) : String
            match = Software::Settings::Default::DependencyRequest.match(request)

            unless match
                raise ArgumentError.new(Software::Settings::Default::InvalidDependency % request.inspect)
            end
            target = preferenceTarget(request: match[1])

            if target.fullName == consumer.fullName
                raise ArgumentError.new(Default::AdditionalDependency::SelfReference)
            end
            constraint = match[2]? || Software::Settings::Default::AnyVersion

            unless target.version.empty?
                if match[2]?
                    raise ArgumentError.new(Software::Settings::Default::InvalidDependency % request.inspect)
                end
                constraint = "=#{target.version}"
            end
            descriptor = "#{target.fullName}#{constraint}#{match[3]?}"
            dependency = Software::Settings.parseAdditionalDependency(descriptor)
            candidate = getAvailableSoftware(target.fullName).greatestVersion(condition: constraint)

            if candidate.version.empty? || !dependency.options.all? { |name| candidate.optionExist(name) }
                raise ArgumentError.new(Default::AdditionalDependency::Unavailable % descriptor)
            end
            versions = getAvailableSoftware(consumer.fullName).versions

            if versions.any? { |item| (consumer.version.empty? || item.version == consumer.version) && item.dependencyIsUnique(target.fullName) }
                raise ArgumentError.new(Default::AdditionalDependency::Unique % target.fullName)
            end
            return descriptor
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Match saved names even after the dependency has disappeared from the ports.
        private def savedDependency(entries : Array(String), request : String) : String
            matches = entries.select do |entry|
                dependency = Software::Settings.parseAdditionalDependency(entry)
                names = [entry, entry.partition(':').last, dependency.fullName, dependency.name]

                if dependency.versionDescriptor == Software::Settings::Default::AnyVersion
                    names << entry.sub(dependency.versionDescriptor, "") << entry.partition(':').last.sub(dependency.versionDescriptor, "")
                end
                if dependency.versionDescriptor.starts_with?('=')
                    names << entry.sub('=', '-') << entry.partition(':').last.sub('=', '-')
                end
                names.any? { |name| name.compare(request, case_insensitive: true) == 0 }
            end
            if matches.empty?
                raise ArgumentError.new(Default::AdditionalDependency::Missing)
            end
            if matches.size > 1
                raise ArgumentError.new(Default::AdditionalDependency::Ambiguous)
            end
            return matches.first
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def changeAdditionalDependency(request : String, dependency : String, add : Bool)
            software = preferenceTarget(request: request, removing: !add, additional: true)
            settings = localPreferences(software)
            entries = settings.additionalDependencies

            if add
                entry = dependencyDescriptor(request: dependency, consumer: software)

                if entries.includes?(entry)
                    puts Default::AdditionalDependency::Duplicate % software.fullName
                    return
                end
                entries << entry
            else
                entries.delete(savedDependency(entries, dependency))
            end
            savePreferences(software: software, settings: settings)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showAdditionalDependencies(request : String)
            software = preferenceTarget(request: request, removing: true, additional: true)
            name = software.version.empty? ? software.fullName : software.fullVersionName
            versions = getAvailableSoftware(software.fullName).versions

            scopes = preferenceTargets(blocked: false).select do |item|
                item.fullName == software.fullName && (software.version.empty? || item.version.empty? || item.version == software.version)
            end
            if scopes.empty?
                puts Default::AdditionalDependency::Empty % name
                return
            end
            Core::Notification.runningProcess(Default::AdditionalDependency::Heading % name.colorize(Core::Colour::Default::Green))
            scopes.sort_by(&.version).each do |scope|
                title = scope.version.empty? ? Default::AdditionalDependency::General : scope.version
                puts "    #{title.colorize(Core::Colour::Default::SoftwareVersion)}"
                applicable = versions.select { |version| scope.version.empty? || scope.version == version.version }

                localPreferences(scope).additionalDependencies.each do |entry|
                    dependency = Software::Settings.parseAdditionalDependency(entry)

                    supplied = !applicable.empty? && applicable.all? do |version|
                        version.recipeDependencies.any? do |item|
                            item.fullName == dependency.fullName && item.versionDescriptor == dependency.versionDescriptor && item.options.sort == dependency.options.sort
                        end
                    end
                    suffix = supplied ? Default::AdditionalDependency::Supplied : ""
                    puts "        #{Core::Notification.colourVersionComparisons(entry, Core::Colour::Default::Green)}#{suffix}"
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
