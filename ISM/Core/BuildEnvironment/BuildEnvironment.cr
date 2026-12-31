module ISM
    module Core
        class BuildEnvironment

            def self.verifyLinker(provider : Software::Information, path : String)
                entry = Entry.new(scope: String.new, provider: provider.fullVersionName, name: Software::BuildRequirements::Default::Program,
                                  operation: Software::ProvidedEnvironmentVariable::Default::Set, path: path)

                BuildPath.new(entry: entry, provider: provider, root: Ism.hostSettings.targetPath, chroot: Ism.targetSystemInformation.handleChroot).verify
            rescue failure
                ISM::Error.propagate(failure)
            end

            getter entries = Array(Entry).new

            def add(consumer : Software::Information, provider : Software::Information, scope : String)
                provider.providedEnvironment.each do |variable|
                    unless variable.scope == Software::ProvidedEnvironmentVariable::Default::Dependency
                        next
                    end

                    path = variable.expand(software: provider)

                    if variable.operation == Software::ProvidedEnvironmentVariable::Default::Set
                        previous = @entries.find do |entry|
                            entry.name == variable.name && entry.path != path &&
                                (scope.empty? || entry.scope.empty? || entry.scope == scope)
                        end

                        if previous
                            raise Conflict.new(Default::Conflict % {consumer.fullVersionName, variable.name, previous.provider, provider.fullVersionName})
                        end
                    end
                    @entries << Entry.new(scope, provider.fullVersionName, variable.name, variable.operation, path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fingerprint : String
                if @entries.empty?
                    return String.new
                end

                fields = @entries.map { |entry| {entry.scope, entry.provider, entry.name, entry.operation, entry.path} }
                return Digest::SHA512.hexdigest(fields.inspect)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def verify(provider : Software::Information, root : String, chroot : Bool = false)
                @entries.each do |entry|
                    unless entry.provider == provider.fullVersionName
                        next
                    end
                    BuildPath.new(entry, provider, root, chroot).verify
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Compose the search path as data before launching the command.
            def apply(scope : String, overrides : Hash(String, String), explicit : Hash(String, String), prefix : String, output : Hash(String, String))
                selected = @entries.select { |entry| entry.scope.empty? || entry.scope == scope }

                selected.group_by(&.name).each do |name, group|
                    unless overrides.has_key?(name) || explicit.has_key?(name)
                        paths = group.uniq(&.path)

                        if paths.first.operation == Software::ProvidedEnvironmentVariable::Default::Set
                            output[name] = File.join(prefix, paths.first.path)
                        else
                            before, after = paths.partition { |entry| entry.operation == Software::ProvidedEnvironmentVariable::Default::Prepend }
                            values = before.map { |entry| File.join(prefix, entry.path) }

                            if current = output[name]?.presence
                                values << current
                            end

                            output[name] = (values + after.map { |entry| File.join(prefix, entry.path) }).join(':')
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
