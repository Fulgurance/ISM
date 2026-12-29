module ISM
    abstract class LanguagePackage < ISM::Software
        class PipBootstrap < LanguagePackage
            def prepareInstallation
                super

                source = File.join(inSourceBuildPath, Default::Source)
                backend = File.join(inSourceBuildPath, Default::Backend)
                prefix = Python::Default::PythonOptionPrefix
                series = activeOptionNames.select(&.starts_with?(prefix))

                if series.empty? || !File.file?(workspaceFile(path: File.join(source, Default::Module))) ||
                   !File.file?(workspaceFile(path: File.join(backend, Default::BuildBackend)))
                    raise ArgumentError.new(Python::Default::MissingSource % inSourceBuildPath)
                end

                environment = Python::Default::PipEnvironment.dup
                environment[Default::SearchPath] = [source, backend].join(Default::PathSeparator)
                arguments = Default::Arguments + [stagedPath, inSourceBuildPath]

                series.each do |option|
                    version = option.lchop(prefix)
                    Ism.buildSeries = version
                    python = ISM::PythonDependency.new(software: @information, versionSeries: version)

                    runFile(file: File.basename(python.executable), path: Process.quote(File.dirname(python.executable)),
                            arguments: Process.quote(arguments), environment: environment)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                Ism.buildSeries = String.new
            end
        end
    end
end
