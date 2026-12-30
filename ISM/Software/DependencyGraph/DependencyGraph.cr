module ISM

    class Software

        # Only current declarations and the permitted version set drive selection.
        class DependencyGraph

            # Keep inactive options and pass requirements separate from the base list.
            def self.entries(software : Information)
                entries = (software.declaredDependencies + software.declaredBuildDependencies).map { |dependency| {"", dependency} }

                software.options.each do |option|
                    (option.declaredDependencies + option.declaredBuildDependencies).each do |dependency|
                        entries << {option.name, dependency}
                    end
                end
                return entries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.matches(available : AvailableSoftware, requirement : String)
                if available.versions.empty? || requirement.empty?
                    return available.versions
                elsif requirement.starts_with?('[') || requirement.includes?('>') || requirement.includes?('<')
                    return available.getVersionsByCondition(condition: requirement)
                end
                return available.versions.select { |entry| entry.version == requirement.lchop('=') }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.inventory(available : AvailableSoftware)
                return Core::Data.encodeScalar(available.versions.map { |entry| entry.version }.sort.join(","))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
