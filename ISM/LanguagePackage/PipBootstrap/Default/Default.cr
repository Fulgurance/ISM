module ISM
    abstract class LanguagePackage < ISM::Software
        class PipBootstrap < LanguagePackage
            module Default
                Source = "src"
                Backend = "bootstrap"
                Module = "pip/__main__.py"
                BuildBackend = "setuptools/build_meta.py"
                SearchPath = "PYTHONPATH"
                PathSeparator = ":"
                Arguments = %w(-P -S -m pip --isolated --disable-pip-version-check install --no-index --no-deps
                               --no-cache-dir --no-build-isolation --no-binary=:all: --no-compile --ignore-installed --root)
            end
        end
    end
end
