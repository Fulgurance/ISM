module ISM

    module Option

        class Settings

            class Show

                module Default

                    RecoveryPath = "Recovery path"
                    TargetPath = "Target path"
                    Tools = "Tools"
                    Sources = "Sources"
                    SystemRoot = "/"
                    SecurityPolicy = "Policy"
                    SecuritySeverity = "Minimum severity"
                    DefaultMirror = "Default mirror"
                    BuildKernelOptionsAsModule = "Kernel modules"
                    AutoBuildKernel = "Build kernel"
                    AutoDeployServices = "Deploy services"
                    BuildJobs = "Build jobs"
                    MemoryPerJob = "Memory per job"
                    Parallelism = "Parallelism"
                    BuildOptions = "Compiler flags"
                    Architecture = "Architecture"
                    Vendor = "Vendor"
                    OperatingSystem = "OS"
                    Abi = "ABI"
                    Triplet = "Triplet"
                    SystemName = "Name"
                    SystemFullName = "Full name"
                    SystemId = "ID"
                    SystemRelease = "Release"
                    SystemCodeName = "Code name"
                    SystemDescription = "Description"
                    SystemVersion = "Version"
                    SystemVersionId = "Version ID"
                    SystemAnsiColor = "ANSI colour"
                    SystemCpeName = "CPE name"
                    SystemHomeUrl = "Home URL"
                    SystemSupportUrl = "Support URL"
                    SystemBugReportUrl = "Bug report URL"
                    SystemPrivacyPolicyUrl = "Privacy policy URL"
                    SystemBuildId = "Build ID"
                    SystemVariant = "Variant"
                    SystemVariantId = "Variant ID"

                    Paths = "Host paths"
                    Columns = ["Settings", "Host", "Target"]
                    Groups = {SecurityPolicy, BuildKernelOptionsAsModule, BuildJobs, Architecture, SystemName, SystemHomeUrl, SystemBuildId}

                    ShortText = "-s"
                    LongText = "show"
                    Description = "Display current settings for the host and target."
                    Usage = "#{CommandLine::Default::Name} settings show"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings show"}

                end
            end
        end
    end
end
