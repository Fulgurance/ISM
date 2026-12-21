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
                Fields = {"    name: ", "    value: ", "    operation: "}
                SafePath = /\A\/(?:usr|opt)\/[A-Za-z0-9_+.-]+(?:\/[A-Za-z0-9_+.-]+)*\z/

            end

            def_clone

            getter name : String
            getter value : String
            getter operation : String

            def initialize(@name, @value, @operation)
            end

            def self.parse(lines : Array(String), software : Information)
                error = ArgumentError.new(Default::Invalid % software.fullVersionName)
                seen = Set(String).new
                normalized = Array(String).new
                scoped = false

                lines.each do |line|
                    if line.starts_with?("    scope:")
                        if scoped || normalized.empty? || normalized.size % 3 != 0 || line != "    scope: dependency"
                            raise error
                        end
                        scoped = true
                    else
                        scoped = false
                        normalized << line
                    end
                end
                normalized.each_slice(3) do |fields|
                    unless fields.size == 3
                        raise error
                    end
                    Default::Fields.each_with_index do |prefix, index|
                        unless fields[index].starts_with?(prefix)
                            raise error
                        end
                        fields[index] = fields[index].lchop(prefix)
                    end
                    variable = new(fields[0], fields[1], fields[2])

                    unless seen.add?(variable.name)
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
