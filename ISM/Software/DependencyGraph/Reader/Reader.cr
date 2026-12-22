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
        end
    end
end
