module ISM
    class Software
        class DependencyGraph
            class Plan
                @loaded = Set(String).new
                @rows = Reader::Index.new
                @remaining : Int64 = Default::Budget.to_i64
                @matches = Hash(Tuple(String, String, String), Array(Information)).new

                def initialize(roots : Array(Information))
                    ISM::Error.guard do
                        roots.each { |root| register(root) }
                    end
                end

                def register(owner : Information)
                    unless @remaining > 0 && @loaded.add?(owner.fullVersionName)
                        return
                    end

                    path = File.join(owner.mainDirectoryPath, Default::Filename)
                    size = File.info?(path, follow_symlinks: false).try(&.size)

                    unless size && size <= @remaining && size <= Default::Limit
                        return
                    end

                    @remaining -= size
                    @rows.merge!(Reader.load(path, size))
                rescue IO::Error
                    # Graph files are optional.
                end

                # Accept a precomputed order only for the complete live set, newest first.
                private def ordered(matches, row, inventory)
                    if row && row[0] == inventory
                        remaining = matches.to_h { |entry| {entry.version, entry} }

                        result = [] of Information
                        order = row[1].split(',')

                        order.each do |version|
                            entry = remaining.delete(version)

                            unless entry
                                break
                            end
                            if !result.empty? && SemanticVersion.parse(result.last.version) <= SemanticVersion.parse(version)
                                break
                            end
                            result << entry
                        end
                        if result.size == matches.size && order.size == matches.size
                            return result
                        end
                    end
                    matches.sort_by { |entry| SemanticVersion.parse(entry.version) }.reverse!
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def select(dependency : Dependency, available : AvailableSoftware) : Information
                    requirement = dependency.versionDescriptor
                    name = dependency.fullName
                    inventory = DependencyGraph.inventory(available)
                    choices = @matches[{name, requirement, inventory}] ||= ordered(
                        DependencyGraph.matches(available, requirement), Reader.branch(@rows[{name, requirement}]?), inventory)

                    if requirement != ">=0.0.0" && (requirement.includes?('>') || requirement.includes?('<'))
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
