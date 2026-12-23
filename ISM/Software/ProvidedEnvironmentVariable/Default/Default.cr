module ISM
    class Software
        struct ProvidedEnvironmentVariable
            module Default

                Meson = "MESON"
                Executables = %w(PYTHON PERL RUBY RUSTC CARGO LLVM_CONFIG NODE CMAKE QMAKE) + [Meson]
                Directories = %w(JAVA_HOME LLVM_DIR QT_BINDIR)
                SearchPaths = %w(PKG_CONFIG_PATH CMAKE_PREFIX_PATH CMAKE_PROGRAM_PATH)
                Set = "set"
                Prepend = "prepend"
                Append = "append"
                Invalid = "Invalid PROVIDEDENVIRONMENT declaration for %s. Check the name, path and operation."
                Local = "local"
                SourceToken = "${sourcePath}"
                LocalName = /\A(?:KBUILD_[A-Z_]+|LIB[A-Z0-9]+_SYS_USE_PKG_CONFIG|CARGO_NET_OFFLINE)\z/
                LocalValue = /\A(?:[A-Za-z0-9_+-]+|\$\{sourcePath\}(?:\/[A-Za-z0-9_+-]+)+)\z/
                Offline = "CARGO_NET_OFFLINE"
                Enabled = "true"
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
