module ISM
    module CommandLine::Context

        getter securityAssessment : Core::Security::Assessment?
        getter securityVersions = Hash(Tuple(String, String, Array(String)), String).new

        # The generated installer reuses the dependency selections approved in the parent process.
        def securityVersion(dependency : Software::Dependency) : String
            review = @securityAssessment

            if !@planningSoftware && !review && @securityVersions.empty?
                return getAvailableSoftware(dependency.fullName).greatestVersion(condition: dependency.versionDescriptor).version
            end

            key = {dependency.fullName, dependency.versionDescriptor, dependency.options.sort}
            pinned = @securityVersions[key]?
            available = permitted(getAvailableSoftware(dependency.fullName))

            if pinned && available.versions.any? { |entry| entry.version == pinned }
                return pinned
            end

            graph = @dependencyGraph
            selected = graph ? graph.select(dependency, available) : available.greatestVersion(condition: dependency.versionDescriptor)

            if !review
                return selected.version
            end

            preferred = review.prefer(available: available, selected: selected, requirement: dependency.versionDescriptor, options: dependency.options)

            if preferred.version != selected.version
                @securityVersions[key] = preferred.version
            end

            return preferred.version
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
