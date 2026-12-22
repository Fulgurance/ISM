module ISM
    class PythonDependency
        module Default

            PackageFullName = "@ProgrammingLanguages-Main:Python"
            OptionPrefix = "Python-"
            PassPrefix = "Pass"
            SeriesFormat = "%d.%d"
            InterpreterFormat = "python%s"
            PrivatePrefixFormat = "/usr/lib/python/%s"
            PrivateSitePackagesFormat = "lib/python%s/site-packages"
            GlobalMajorExecutableFormat = "/usr/bin/python%d"
            GlobalMinorExecutableFormat = "/usr/bin/python%s"
            GlobalExecutable = "/usr/bin/python"
            BinDirectory = "bin"
            MissingInstallationText = "No installed Python release satisfies the requirements of %s."

        end
    end
end
