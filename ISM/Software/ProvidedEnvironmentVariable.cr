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
                lines.each_slice(3) do |fields|
                    raise error unless fields.size == 3
                    Default::Fields.each_with_index do |prefix, index|
                        raise error unless fields[index].starts_with?(prefix)
                        fields[index] = fields[index].lchop(prefix)
                    end
                    variable = new(fields[0], fields[1], fields[2])
                    raise error unless seen.add?(variable.name)
                    variable.expand(software)
                    software.providedEnvironment << variable
                end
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
            end

        end

    end

end
