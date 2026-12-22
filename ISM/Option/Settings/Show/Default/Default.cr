module ISM
    module Option
        class Settings
            class Show
                module Default
                    Root = "Root"
                    Tools = "Tools"
                    Sources = "Sources"
                    SystemRoot = "/"
                    SecurityPolicy = "Policy"
                    SecuritySeverity = "Minimum severity"
                    DefaultMirror = "Default mirror"
                    BuildKernelOptionsAsModule = "Kernel modules"
                    AutoBuildKernel = "Build kernel"
                    AutoDeployServices = "Deploy services"
                    MakeOptions = "Make options"
                    BuildOptions = "Compiler flags"
                    SystemTargetArchitecture = "Architecture"
                    SystemTargetVendor = "Vendor"
                    SystemTargetOs = "OS"
                    SystemTargetAbi = "ABI"
                    SystemTarget = "Target"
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

                    ShortText = "-s"
                    LongText = "show"
                    Description = "Display current settings for the system and chroot."
                    Usage = "#{CommandLine::Default::Name} settings show"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings show"}

                end
            end
        end
    end
end
