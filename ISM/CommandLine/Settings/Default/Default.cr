module ISM
    class CommandLine
        class Settings
            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"

                ErrorInvalidValueText = "Invalid value detected: "
                ErrorBuildJobsInvalidValueAdviceText = "Enter a positive job count."
                ErrorChrootBuildJobsInvalidValueAdviceText = "Enter a positive job count."
                ErrorChrootPathNotSetText = "The root path for the new system is not set. Please set it first."

                #Class related
                BuildJobsFilter = /\A[1-9][0-9]{0,4}\z/
                UnsafeDirectory = "Unsafe ISM settings directory or parent at %s"
                RootOwner = "0"
                SharedWriteMask = 0o022
                HostDirectoryMode = 0o755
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
                BuildJobs = "1"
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
