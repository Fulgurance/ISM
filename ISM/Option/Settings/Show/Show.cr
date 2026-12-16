module ISM

    module Option

        class Settings

            class Show < CommandLine::Option

                module Default

                    ShortText = "-s"
                    LongText = "show"
                    Description = "Display current settings for the system and chroot."
                    Usage = "#{CommandLine::Default::Name} settings show"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings show"}
                    TitleText = "Current #{CommandLine::Default::Name} settings"

                    #Generic titles
                    GlobalText = "(Global)"
                    RootPathText = "Root path"
                    ToolsPathText = "Tools path"
                    SourcesPathText = "Sources path"

                    #Host titles
                    SystemText = "(System)"
                    DefaultMirrorText = "Default mirror"
                    AutoBuildKernel = "Auto build the kernel"
                    BuildKernelOptionsAsModule = "Build kernel options as module"
                    AutoDeployServicesText = "Automatically deploy services"
                    MakeOptionsText = "Make options"
                    BuildOptionsText = "Build options"
                    SystemTargetArchitectureText = "System target architecture"
                    SystemTargetVendorText = "System target vendor"
                    SystemTargetOsText = "System target OS"
                    SystemTargetAbiText = "System target ABI"
                    SystemTargetText = "System target"
                    SystemNameText = "System name"
                    SystemFullNameText = "System full name"
                    SystemIdText = "System id"
                    SystemReleaseText = "System release"
                    SystemCodeNameText = "System code name"
                    SystemDescriptionText = "System description"
                    SystemVersionText = "System version"
                    SystemVersionIdText = "System version ID"
                    SystemAnsiColorText = "System ANSI color"
                    SystemCpeNameText = "System CPE name"
                    SystemHomeUrlText = "System home url"
                    SystemSupportUrlText = "System support url"
                    SystemBugReportUrlText = "System bug report url"
                    SystemPrivacyPolicyUrlText = "System privacy policy url"
                    SystemBuildIdText = "System build ID"
                    SystemVariantText = "System variant"
                    SystemVariantIdText = "System variant ID"

                    #Chroot title
                    PolicyText = "Security policy"
                    SeverityText = "Minimum security severity"
                    ChrootText = "(Chroot)"
                    ChrootDefaultMirrorText = "Chroot Default mirror"
                    ChrootAutoBuildKernel = "Chroot Auto build the kernel"
                    ChrootBuildKernelOptionsAsModule = "Chroot Build kernel options as module"
                    ChrootAutoDeployServicesText = "Chroot automatic service deployment"
                    ChrootMakeOptionsText = "Chroot make options"
                    ChrootBuildOptionsText = "Chroot build options"
                    ChrootSystemTargetArchitectureText = "Chroot target architecture"
                    ChrootSystemTargetVendorText = "Chroot target vendor"
                    ChrootSystemTargetOsText = "Chroot target OS"
                    ChrootSystemTargetAbiText = "Chroot target ABI"
                    ChrootSystemTargetText = "Chroot target"
                    ChrootSystemNameText = "Chroot name"
                    ChrootSystemFullNameText = "Chroot full name"
                    ChrootSystemIdText = "Chroot id"
                    ChrootSystemReleaseText = "Chroot release"
                    ChrootSystemCodeNameText = "Chroot code name"
                    ChrootSystemDescriptionText = "Chroot description"
                    ChrootSystemVersionText = "Chroot version"
                    ChrootSystemVersionIdText = "Chroot version ID"
                    ChrootSystemAnsiColorText = "Chroot ANSI color"
                    ChrootSystemCpeNameText = "Chroot CPE name"
                    ChrootSystemHomeUrlText = "Chroot home url"
                    ChrootSystemSupportUrlText = "Chroot support url"
                    ChrootSystemBugReportUrlText = "Chroot bug report url"
                    ChrootSystemPrivacyPolicyUrlText = "Chroot privacy policy url"
                    ChrootSystemBuildIdText = "Chroot build ID"
                    ChrootSystemVariantText = "Chroot variant"
                    ChrootSystemVariantIdText = "Chroot variant ID"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    puts "#{Default::TitleText}:".colorize(ISM::Core::Colour::Default::Yellow)
                    puts "\t#{Default::GlobalText}".colorize(ISM::Core::Colour::Default::Green)
                    puts "\t#{Default::RootPathText}: #{Ism.settings.rootPath.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ToolsPathText}: #{Ism.settings.toolsPath.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SourcesPathText}: #{Ism.settings.sourcesPath.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemText}".colorize(ISM::Core::Colour::Default::Green)
                    puts "\t#{Default::PolicyText}: #{Ism.settings.securityPolicy.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SeverityText}: #{Ism.settings.securitySeverity.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::DefaultMirrorText}: #{Ism.settings.defaultMirror.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::BuildKernelOptionsAsModule}: #{Ism.settings.buildKernelOptionsAsModule.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::AutoBuildKernel}: #{Ism.settings.autoBuildKernel.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::AutoDeployServicesText}: #{Ism.settings.autoDeployServices.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::MakeOptionsText}: #{Ism.settings.makeOptions(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::BuildOptionsText}: #{Ism.settings.buildOptions(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemTargetArchitectureText}: #{Ism.settings.systemTargetArchitecture(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemTargetVendorText}: #{Ism.settings.systemTargetVendor(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemTargetOsText}: #{Ism.settings.systemTargetOs(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemTargetAbiText}: #{Ism.settings.systemTargetAbi(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemTargetText}: #{Ism.settings.systemTarget(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemNameText}: #{Ism.settings.systemName(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemFullNameText}: #{Ism.settings.systemFullName(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemIdText}: #{Ism.settings.systemId(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemReleaseText}: #{Ism.settings.systemRelease(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemCodeNameText}: #{Ism.settings.systemCodeName(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemDescriptionText}: #{Ism.settings.systemDescription(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemVersionText}: #{Ism.settings.systemVersion(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemVersionIdText}: #{Ism.settings.systemVersionId(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemAnsiColorText}: #{Ism.settings.systemAnsiColor(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemCpeNameText}: #{Ism.settings.systemCpeName(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemHomeUrlText}: #{Ism.settings.systemHomeUrl(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemSupportUrlText}: #{Ism.settings.systemSupportUrl(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemBugReportUrlText}: #{Ism.settings.systemBugReportUrl(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemPrivacyPolicyUrlText}: #{Ism.settings.systemPrivacyPolicyUrl(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemBuildIdText}: #{Ism.settings.systemBuildId(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemVariantText}: #{Ism.settings.systemVariant(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SystemVariantIdText}: #{Ism.settings.systemVariantId(false).colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootText}".colorize(ISM::Core::Colour::Default::Green)
                    puts "\t#{Default::PolicyText}: #{Ism.settings.targetSecuritySettings.securityPolicy.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::SeverityText}: #{Ism.settings.targetSecuritySettings.securitySeverity.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootDefaultMirrorText}: #{Ism.settings.chrootDefaultMirror.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootBuildKernelOptionsAsModule}: #{Ism.settings.chrootBuildKernelOptionsAsModule.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootAutoBuildKernel}: #{Ism.settings.chrootAutoBuildKernel.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootAutoDeployServicesText}: #{Ism.settings.chrootAutoDeployServices.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootMakeOptionsText}: #{Ism.settings.chrootMakeOptions.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootBuildOptionsText}: #{Ism.settings.chrootBuildOptions.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemTargetArchitectureText}: #{Ism.settings.chrootSystemTargetArchitecture.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemTargetVendorText}: #{Ism.settings.chrootSystemTargetVendor.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemTargetOsText}: #{Ism.settings.chrootSystemTargetOs.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemTargetAbiText}: #{Ism.settings.chrootSystemTargetAbi.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemTargetText}: #{Ism.settings.chrootSystemTarget.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemNameText}: #{Ism.settings.chrootSystemName.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemFullNameText}: #{Ism.settings.chrootSystemFullName.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemIdText}: #{Ism.settings.chrootSystemId.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemReleaseText}: #{Ism.settings.chrootSystemRelease.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemCodeNameText}: #{Ism.settings.chrootSystemCodeName.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemDescriptionText}: #{Ism.settings.chrootSystemDescription.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemVersionText}: #{Ism.settings.chrootSystemVersion.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemVersionIdText}: #{Ism.settings.chrootSystemVersionId.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemAnsiColorText}: #{Ism.settings.chrootSystemAnsiColor.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemCpeNameText}: #{Ism.settings.chrootSystemCpeName.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemHomeUrlText}: #{Ism.settings.chrootSystemHomeUrl.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemSupportUrlText}: #{Ism.settings.chrootSystemSupportUrl.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemBugReportUrlText}: #{Ism.settings.chrootSystemBugReportUrl.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemPrivacyPolicyUrlText}: #{Ism.settings.chrootSystemPrivacyPolicyUrl.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemBuildIdText}: #{Ism.settings.chrootSystemBuildId.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemVariantText}: #{Ism.settings.chrootSystemVariant.colorize(ISM::Core::Colour::Default::Green)}"
                    puts "\t#{Default::ChrootSystemVariantIdText}: #{Ism.settings.chrootSystemVariantId.colorize(ISM::Core::Colour::Default::Green)}"
                end

            end

        end

    end

end
