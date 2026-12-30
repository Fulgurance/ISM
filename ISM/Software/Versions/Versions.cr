module ISM

    class Software

        # One immutable ordering per software and catalogue snapshot.
        class Versions

            getter policy : String
            getter path : String
            @positions = Hash(String, Int32).new
            @families = Hash(String, String).new
            @names = Set(String).new
            @@cache = Hash(String, Versions).new

            def self.reset
                @@cache.clear
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.current(port : String, name : String)
                path = File.join(Ism.hostSettings.targetPath, ISM::Path::SoftwaresDirectory, port, name, Default::Filename)

                @@cache[path] ||= read(path)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.snapshot(path : String, content : String)
                @@cache[path] = new(path: path, text: content)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.read(path : String)
                new(path, PatchInformation.readRegular(path: path))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def initialize(@path : String, text : String)
                @policy = ISM::Error.guard { parse(text) }
            end

            private def parse(text : String) : String
                rows = text.lines.reject(&.empty?)
                invalid = Default::Invalid % @path
                policy = rows[1]?.to_s.lchop("    ")

                unless rows[0]? == Default::Policy && rows[1]? == "    #{policy}" && {Default::Single, Default::Family, Default::Full}.includes?(policy) && rows[2]? == Default::Header
                    raise ArgumentError.new(invalid)
                end

                i = 3
                seen = Set(String).new
                labels = Set(String).new

                while i < rows.size
                    family = rows[i].lchop(Default::Name)

                    unless rows[i].starts_with?(Default::Name) && Default::Identifier.matches?(family) && labels.add?(family.downcase) && rows[i + 1]? == Default::Releases
                        raise ArgumentError.new(invalid)
                    end

                    @names << family
                    i += 2
                    first = i

                    while i < rows.size && rows[i].starts_with?(Default::Item)
                        version = rows[i].lchop(Default::Item)

                        unless Default::Identifier.matches?(version) && version.bytesize <= Default::MaxLength
                            raise ArgumentError.new(invalid)
                        end

                        unless seen.add?(version.downcase)
                            raise ArgumentError.new(Default::Duplicate % {version, @path})
                        end

                        @positions[version] = @positions.size
                        @families[version] = family
                        i += 1
                    end

                    if i == first
                        raise ArgumentError.new(invalid)
                    end
                end

                if @positions.empty?
                    raise ArgumentError.new(invalid)
                end

                policy
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def rank(version : String) : Int32
                @positions[version]? || raise ArgumentError.new(Default::Missing % {version, @path})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def family(version : String) : String
                @families[version]? || raise ArgumentError.new(Default::Missing % {version, @path})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def slot(version : String) : String
                group = family(version)

                case @policy
                when Default::Family then group
                when Default::Full then version
                else String.new
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def validateSuccessor(nextHistory : Versions)
                last = -1

                if policy != nextHistory.policy
                    raise ArgumentError.new(Default::Changed % nextHistory.path)
                end

                @positions.each_key do |version|
                    current = nextHistory.rank(version)

                    if current <= last || family(version) != nextHistory.family(version)
                        raise ArgumentError.new(Default::Changed % nextHistory.path)
                    end

                    last = current
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def select(entries : Array(Information), expression : String)
                selector = Default::Selector.match(expression)
                group = selector.try(&.[1])
                requirement = selector ? expression.lchop(selector[0]) : expression
                invalid = Default::InvalidRange % {expression, @path}

                if group && !@names.includes?(group)
                    raise ArgumentError.new(Default::UnknownFamily % {group, @path})
                end

                bounds = [] of Tuple(String, Int32)

                unless requirement.empty?
                    requirement.split(Default::Range).each do |part|
                        match = Default::Bound.match(part) || raise ArgumentError.new(invalid)
                        bounds << {match[1]? || "=", rank(match[2])}
                    end

                    if bounds.size > 2 || (bounds.size == 2 && (!bounds.first[0].starts_with?('>') || !bounds.last[0].starts_with?('<') || bounds.first[1] > bounds.last[1]))
                        raise ArgumentError.new(invalid)
                    end
                end

                entries.select do |entry|
                    position = rank(entry.version)

                    (!group || group == family(entry.version)) && bounds.all? do |operator, boundary|
                        case operator
                        when ">" then position > boundary
                        when ">=" then position >= boundary
                        when "<" then position < boundary
                        when "<=" then position <= boundary
                        else position == boundary
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
