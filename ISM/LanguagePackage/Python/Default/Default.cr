module ISM
    abstract class LanguagePackage < ISM::Software
        class Python < LanguagePackage
            module Default

                MissingPythonGroup = "The Python source installer requires a Python option group."
                PythonOptionPrefix = "Python-"
                ProjectFiles = {"pyproject.toml", "setup.py"}
                MissingSource = "Expected an extracted Python source project in %s"
                PipEnvironment = {"PIP_CONFIG_FILE" => "/dev/null"}
                PipInstallArguments = %w(-I -m pip --isolated --disable-pip-version-check install
                                         --root-user-action=ignore --no-index --no-deps --no-build-isolation
                                         --no-cache-dir --no-binary=:all: --target)
                PythonBinDirectory = "bin"
                PythonSharedDataDirectory = "share"
                SystemInstallDirectory = "usr"
                CopyDirectoryContents = "."

            end
        end
    end
end
