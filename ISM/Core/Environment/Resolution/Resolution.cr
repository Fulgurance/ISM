module ISM::Core::Environment
    class Resolution
        getter values = Values.new
        getter origins = Values.new
        getter paths = Values.new

        def initialize
        end

        def resolve(providers : Providers, scope : String, preferences : Values, root : String, verify : Bool)
            candidates = providers.reject(&.passEnabled).select { |item| item.providedEnvironment.any? { |v| v.scope == scope } }

            groups = candidates.group_by(&.fullName)

            groups.keys.sort.each do |identity|
                versions = groups[identity]

                preferred = versions.select do |item|
                    item.providedEnvironment.any? do |v|
                        v.scope == scope && preferences[v.name]? == v.expand(software: item)
                    end
                end

                selected = (preferred.empty? ? versions : preferred).max_by { |item| SemanticVersion.parse(item.version) }

                check = ISM::Core::BuildEnvironment.new

                selected.providedEnvironment.each do |v|
                    unless v.scope == scope
                        next
                    end

                    path = v.expand(software: selected)
                    check.entries << ISM::Core::BuildEnvironment::Entry.new(scope: scope, provider: selected.fullVersionName,
                        name: v.name, operation: v.operation, path: path)

                    if v.name == Declaration::PathName
                        @paths[path] = selected.fullVersionName
                        next
                    end

                    if selectedValue = preferences[v.name]?
                        if selectedValue != path
                            next
                        end
                    end

                    if v.operation == Declaration::Set
                        if @values.has_key?(v.name) && @values[v.name] != path
                            raise ArgumentError.new(Default::Conflict % v.name)
                        end

                        @values[v.name] = path
                    else
                        list = @values.fetch(v.name, String.new).split(':', remove_empty: true)

                        if v.operation == Declaration::Prepend
                            list.unshift(path)
                        else
                            list << path
                        end

                        @values[v.name] = list.uniq.join(':')
                    end

                    @origins[v.name] = selected.fullVersionName
                end

                if verify
                    check.verify(provider: selected, root: root, chroot: true)
                end
            end

            preferences.each do |name, value|
                if scope == Default::Build && Default::Flags.includes?(name)
                    @values[name] = value
                    @origins[name] = Default::Administrator
                elsif scope == Declaration::System && Declaration::Directories.includes?(name) && @values[name]? != value
                    raise ArgumentError.new(Default::Missing % {name, name})
                end
            end
            self
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def render
            String.build do |io|
                @values.keys.sort.each do |name|
                    unless Declaration::Directories.includes?(name) && Declaration::SafePath.matches?(@values[name])
                        raise ArgumentError.new(Default::InvalidChoice)
                    end
                    io << Default::Export % {name, @values[name]}
                end
                @paths.each_key { |path| io << Default::Append % path }
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
