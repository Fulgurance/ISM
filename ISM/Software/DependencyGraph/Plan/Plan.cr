module ISM

    class Software

        class DependencyGraph

            class Plan

                @matches = Hash(Tuple(String, String, String), Array(Information)).new

                def select(dependency : Dependency, available : AvailableSoftware) : Information
                    requirement = dependency.versionDescriptor
                    name = dependency.fullName
                    inventory = DependencyGraph.inventory(available)
                    choices = @matches[{name, requirement, inventory}] ||= DependencyGraph.matches(available: available, requirement: requirement).sort_by(&.versionRank).reverse!

                    if requirement.includes?('>') || requirement.includes?('<')
                        installed = choices.find { |entry| Ism.softwareIsInstalled(entry) }

                        if installed
                            return installed
                        end
                    end
                    choices.first? || Information.new
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
