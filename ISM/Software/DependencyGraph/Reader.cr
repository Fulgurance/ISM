module ISM
    class Software
        class DependencyGraph

            class Reader
                alias Branch = Tuple(String, String)
                alias Index = Hash(Branch, String)

                # A damaged row is a local miss. Recipe data always supplies the constraint.
                def self.load(path : String, budget = Default::Limit) : Index
                    result = Index.new
                    info = File.info?(path, follow_symlinks: false)

                    unless info && info.file? && info.size <= {budget, Default::Limit}.min
                        return result
                    end
                    File.open(path) do |file|
                        unless file.info.same_file?(info)
                            return result
                        end
                        unless file.read_string(Default::Header.bytesize) == Default::Header
                            return result
                        end
                        file.each_line do |line|
                            fields = line.split('\t', limit: 3)

                            unless fields.size == 3
                                next
                            end
                            result[{fields[0], fields[1]}] = line
                        end
                    end
                    result
                rescue IO::Error | ArgumentError
                    Index.new
                end

                def self.branch(line : String?)
                    unless line
                        return nil
                    end
                    fields = line.split('\t', limit: 5)

                    unless fields.size == 5
                        return nil
                    end
                    digest = fields.pop

                    unless Digest::SHA512.hexdigest(fields.join("\t")) == digest
                        return nil
                    end
                    {fields[2], fields[3]}
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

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
