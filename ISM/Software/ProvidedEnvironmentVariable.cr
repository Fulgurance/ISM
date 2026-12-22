module ISM

    class Software

        struct ProvidedEnvironmentVariable

            module Default

                Executables = %w(PYTHON PERL RUBY RUSTC CARGO LLVM_CONFIG NODE CMAKE QMAKE)
                Directories = %w(JAVA_HOME LLVM_DIR QT_BINDIR)
                SearchPaths = %w(PKG_CONFIG_PATH CMAKE_PREFIX_PATH CMAKE_PROGRAM_PATH)
                Set = "set"
                Prepend = "prepend"
                Append = "append"
                Invalid = "Invalid PROVIDEDENVIRONMENT declaration for %s. Check the name, path and operation."
                Dependency = "dependency"
                System = "system"
                Build = "build"
                ScopeField = "    scope: "
                PathName = "PATH"
                Fields = {"    name: ", "    value: ", "    operation: "}
                SafePath = /\A\/(?:usr|opt)\/[A-Za-z0-9_+.-]+(?:\/[A-Za-z0-9_+.-]+)*\z/

            end

            def_clone

            getter name : String
            getter value : String
            getter operation : String

            getter scope : String

            def initialize(@name, @value, @operation, @scope = Default::Dependency)
            end

            def self.parse(lines : Array(String), software : Information)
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

                    unless {Default::Dependency, Default::Build, Default::System}.includes?(scope)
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
                    variable.expand(software)
                    software.providedEnvironment << variable
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def expand(software : Information) : String
                release = SemanticVersion.parse(software.version)
                path = @value.gsub("${version}", software.version).gsub("${name}", software.name)
                path = path.gsub("${majorVersion}", release.major.to_s).gsub("${minorVersion}", release.minor.to_s)
                path = path.gsub("${patchVersion}", release.patch.to_s)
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
