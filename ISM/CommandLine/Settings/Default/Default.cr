module ISM

    class CommandLine

        class Settings

            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"

                ErrorInvalidValueText = "Invalid value detected: "
                ErrorBuildJobsInvalidValueAdviceText = "Enter automatic or a positive job count."
                ErrorTargetBuildJobsInvalidValueAdviceText = "Enter automatic or a positive job count."
                ErrorTargetPathNotSetText = "No target path is configured."

                #Class related
                BuildJobsFilter = /\A(?:automatic|[1-9][0-9]{0,4})\z/
                JobNumber = /\A[1-9][0-9]{0,4}\z/
                UnsafeDirectory = "Unsafe ISM settings directory or parent at %s"
                RootOwner = "0"
                SharedWriteMask = 0o022
                HostDirectoryMode = 0o755
                SettingsFilePath = "#{Path::SettingsDirectory}#{Filename::Settings}"

                #Generic parameters
                TargetPath = "/"
                DefaultMirror = "Uk"
                SecurityPolicy = "interactive"
                SecuritySeverity = "low"
                InvalidSecurity = "Invalid security policy or severity."
                BuildKernelOptionsAsModule = true
                AutoBuildKernel = true
                KernelConfigTargets = { :initial => "defconfig",
                                        :normalize => "olddefconfig"}
                AutoDeployServices = true
                BuildJobs = "automatic"
                MemoryPerJob = "1GiB"
                Parallelism = "automatic"
                BuildOptions = "-march=native -O2 -pipe"

                #Host related parameters
                Architecture = "x86_64"
                Vendor = "unknown"
                OperatingSystem = "linux"
                Abi = "gnu"
                Triplet = "#{Architecture}-#{Vendor}-#{OperatingSystem}-#{Abi}"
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
