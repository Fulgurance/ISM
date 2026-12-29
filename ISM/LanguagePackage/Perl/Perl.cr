module ISM
    abstract class LanguagePackage < ISM::Software
        class Perl < LanguagePackage
            def build
                super

                runPerlMakefileCommand(path: inSourceBuildPath)
                runMakeCommand(path: inSourceBuildPath)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def prepareInstallation
                super

                runMakeCommand(arguments: Default::Install % Process.quote(stagedPath), path: inSourceBuildPath)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
