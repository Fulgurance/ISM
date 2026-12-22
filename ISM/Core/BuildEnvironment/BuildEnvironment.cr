module ISM
    module Core
        class BuildEnvironment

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

            # Emit only validated identifiers. Existing search paths expand in the child shell.
            def exports(scope : String, overrides : Hash(String, String), explicit : Hash(String, String), prefix : String) : String
                selected = @entries.select { |entry| entry.scope.empty? || entry.scope == scope }

                return String.build do |output|
                    selected.group_by(&.name).each do |name, group|
                        if overrides.has_key?(name) || explicit.has_key?(name)
                            next
                        end
                        output << "export " << name << "="
                        paths = group.uniq(&.path)

                        if paths.first.operation == Software::ProvidedEnvironmentVariable::Default::Set
                            output << Process.quote(File.join(prefix, paths.first.path))
                        else
                            before, after = paths.partition { |entry| entry.operation == Software::ProvidedEnvironmentVariable::Default::Prepend }

                            if !before.empty?
                                output << Process.quote(before.map { |entry| File.join(prefix, entry.path) }.join(':'))
                                output << "\"${" << name << ":+:$" << name << "}\""
                                unless after.empty?
                                    output << ":"
                                end
                            else
                                output << "\"${" << name << ":+$" << name << ":}\""
                            end
                            if !after.empty?
                                output << Process.quote(after.map { |entry| File.join(prefix, entry.path) }.join(':'))
                            end
                        end
                        output << " && "
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
