module ISM
    class Software
        struct ProvidedEnvironmentVariable

            def_clone

            getter name : String
            getter value : String
            getter operation : String

            getter scope : String

            def initialize(@name, @value, @operation, @scope = Default::Dependency)
            end

            def self.parse(lines : Array(String), software : Information, versionFamily : String? = nil)
                error = ArgumentError.new(Default::Invalid % software.fullVersionName)
                seen = Set(String).new
                pending = lines.dup

                until pending.empty?
                    fields = pending.shift(3)

                    unless fields.size == 3
                        raise error
                    end

                    scope = Default::Dependency

                    if pending.first?.try(&.starts_with?(Default::ScopeField))
                        scope = pending.shift.lchop(Default::ScopeField)
                    end

                    unless {Default::Dependency, Default::Build, Default::System, Default::Local}.includes?(scope)
                        raise error
                    end

                    Default::Fields.each_with_index do |prefix, index|
                        unless fields[index].starts_with?(prefix)
                            raise error
                        end

                        fields[index] = fields[index].lchop(prefix)
                    end

                    variable = new(name: fields[0], value: fields[1], operation: fields[2], scope: scope)

                    unless seen.add?(scope + variable.name)
                        raise error
                    end

                    variable.expand(software: software, versionFamily: versionFamily)
                    software.providedEnvironment << variable
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def expand(software : Information, versionFamily : String? = nil) : String
                if @scope == Default::Local
                    if @operation != Default::Set || !Default::LocalName.matches?(@name) || !Default::LocalValue.matches?(@value) ||
                       (@name == Default::Offline && @value != Default::Enabled)
                        raise ArgumentError.new(Default::Invalid % software.fullVersionName)
                    end

                    return @value
                end

                release = software.version.split('.')
                path = @value.gsub("${version}", software.version).gsub("${name}", software.name)
                path = path.gsub("${majorVersion}", release[0]).gsub("${minorVersion}", (release[1]? || "0"))
                path = path.gsub("${patchVersion}", (release[2]? || "0"))

                if path.includes?("${versionFamily}")
                    path = path.gsub("${versionFamily}", versionFamily || software.versionFamily)
                end

                scalar = Default::Executables.includes?(@name) || Default::Directories.includes?(@name)
                search = Default::SearchPaths.includes?(@name)
                valid = (scalar && @operation == Default::Set) ||
                        (search && {Default::Prepend, Default::Append}.includes?(@operation))

                if @scope == Default::System
                    valid = (Default::Directories.includes?(@name) && @operation == Default::Set) ||
                            (@name == Default::PathName && @operation == Default::Append)
                end

                if !valid || !Default::SafePath.matches?(path) || path.split('/').any? { |part| part == "." || part == ".." }
                    raise ArgumentError.new(Default::Invalid % software.fullVersionName)
                end
                return path
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
