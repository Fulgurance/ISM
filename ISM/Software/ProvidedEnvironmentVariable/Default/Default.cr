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
        end
    end
end
