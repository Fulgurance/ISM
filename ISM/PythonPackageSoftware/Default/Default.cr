module ISM
    class PythonPackageSoftware < ISM::SemiVirtualSoftware
        module Default

            MissingPythonGroup = "The Python source installer requires a Python option group."
            PythonOptionPrefix = "Python-"
            PipInstallArguments = "-m pip install --root-user-action=ignore --no-dependencies --target %s %s"
            PythonPackageRequirementFormat = "%s==%s"
            PythonBinDirectory = "bin"
            PythonSharedDataDirectory = "share"
            SystemInstallDirectory = "usr"
            CopyDirectoryContents = "."

        end
    end
end
