module ISM
    class CommandLine
        class Settings
            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"

                ErrorInvalidValueText = "Invalid value detected: "
                ErrorMakeOptionsInvalidValueAdviceText = "Use -jX, where X is the number of jobs to run in parallel."
                ErrorChrootMakeOptionsInvalidValueAdviceText = "Use -jX, where X is the number of jobs to run in parallel."
                ErrorChrootPathNotSetText = "The root path for the new system is not set. Please set it first."

                #Class related
                MakeOptionsFilter = /-j[0-9]/
                SettingsFilePath = "#{Path::SettingsDirectory}#{Filename::Settings}"

                #Generic parameters
                RootPath = "/"
                DefaultMirror = "Uk"
                SecurityPolicy = "interactive"
                SecuritySeverity = "low"
                InvalidSecurity = "Invalid security policy or severity."
                BuildKernelOptionsAsModule = true
                AutoBuildKernel = true
                KernelConfigTargets = { :initial => "defconfig",
                                        :normalize => "olddefconfig"}
                AutoDeployServices = true
                MakeOptions = "-j1"
                BuildOptions = "-march=native -O2 -pipe"

                #Host related parameters
                SystemTargetArchitecture = "x86_64"
                SystemTargetVendor = "unknown"
                SystemTargetOs = "linux"
                SystemTargetAbi = "gnu"
                SystemTarget = "#{SystemTargetArchitecture}-#{SystemTargetVendor}-#{SystemTargetOs}-#{SystemTargetAbi}"
                SystemName = "Unknown"
                SystemFullName ="Unknown Linux System"
                SystemId = "?"
                SystemRelease = "?"
                SystemCodeName = "?"
                SystemDescription = "None"
                SystemVersion = "?"
                SystemVersionId = "?"
                SystemAnsiColor = "?"
                SystemCpeName = "Unknown"
                SystemHomeUrl = "None"
                SystemSupportUrl = "None"
                SystemBugReportUrl = "None"
                SystemPrivacyPolicyUrl = "None"
                SystemBuildId = "?"
                SystemVariant = "None"
                SystemVariantId = "None"

            end
        end
    end
end
