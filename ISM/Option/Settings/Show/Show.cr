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

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                alias View = ISM::Core::Display
                alias Paint = ISM::Core::Colour::Default

                def start
                    settings = Ism.settings
                    target = settings.targetSecuritySettings
                    View.heading("General")
                    View.field("Root path", settings.rootPath, Paint::Lavender)
                    View.field("Tools path", settings.toolsPath, Paint::Lavender)
                    View.field("Sources path", settings.sourcesPath, Paint::Lavender)
                    widths = View.widths(21, 26, 26)
                    puts
                    View.row(widths, {"Security", "System", "Chroot"}, {Paint::Green, Paint::White, Paint::White})
                    puts
                    View.row(widths, {"Policy", settings.securityPolicy, target.securityPolicy}, {Paint::White, Paint::Amber, Paint::Amber})
                    View.row(widths, {"Minimum severity", settings.securitySeverity, target.securitySeverity}, {Paint::White, Paint::Purple, Paint::Purple})
                    puts
                    View.row(widths, {"Build", "System", "Chroot"}, {Paint::Green, Paint::White, Paint::White})
                    puts
                    View.row(widths, {"Default mirror", settings.defaultMirror, settings.chrootDefaultMirror}, {Paint::White, Paint::Lavender, Paint::Lavender})
                    View.row(widths, {"Kernel modules", settings.buildKernelOptionsAsModule, settings.chrootBuildKernelOptionsAsModule}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Build kernel", settings.autoBuildKernel, settings.chrootAutoBuildKernel}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Deploy services", settings.autoDeployServices, settings.chrootAutoDeployServices}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Make options", settings.makeOptions(false), settings.chrootMakeOptions}, {Paint::White, Paint::Amber, Paint::Amber})
                    View.row(widths, {"Compiler flags", settings.buildOptions(false), settings.chrootBuildOptions}, {Paint::White, Paint::Purple, Paint::Purple})
                    View.row(widths, {"Architecture", settings.systemTargetArchitecture(false), settings.chrootSystemTargetArchitecture}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Vendor", settings.systemTargetVendor(false), settings.chrootSystemTargetVendor}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"OS", settings.systemTargetOs(false), settings.chrootSystemTargetOs}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"ABI", settings.systemTargetAbi(false), settings.chrootSystemTargetAbi}, {Paint::White, Paint::Green, Paint::Green})
                    puts
                    View.row(widths, {"System details", "System", "Chroot"}, {Paint::Green, Paint::White, Paint::White})
                    puts
                    View.row(widths, {"Target", settings.systemTarget(false), settings.chrootSystemTarget}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Name", settings.systemName(false), settings.chrootSystemName}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Full name", settings.systemFullName(false), settings.chrootSystemFullName}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"ID", settings.systemId(false), settings.chrootSystemId}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Release", settings.systemRelease(false), settings.chrootSystemRelease}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Code name", settings.systemCodeName(false), settings.chrootSystemCodeName}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Description", settings.systemDescription(false), settings.chrootSystemDescription}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Version", settings.systemVersion(false), settings.chrootSystemVersion}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Version ID", settings.systemVersionId(false), settings.chrootSystemVersionId}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"ANSI colour", settings.systemAnsiColor(false), settings.chrootSystemAnsiColor}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"CPE name", settings.systemCpeName(false), settings.chrootSystemCpeName}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Home URL", settings.systemHomeUrl(false), settings.chrootSystemHomeUrl}, {Paint::White, Paint::Lavender, Paint::Lavender})
                    View.row(widths, {"Support URL", settings.systemSupportUrl(false), settings.chrootSystemSupportUrl}, {Paint::White, Paint::Lavender, Paint::Lavender})
                    View.row(widths, {"Bug report URL", settings.systemBugReportUrl(false), settings.chrootSystemBugReportUrl}, {Paint::White, Paint::Lavender, Paint::Lavender})
                    View.row(widths, {"Privacy policy URL", settings.systemPrivacyPolicyUrl(false), settings.chrootSystemPrivacyPolicyUrl}, {Paint::White, Paint::Lavender, Paint::Lavender})
                    View.row(widths, {"Build ID", settings.systemBuildId(false), settings.chrootSystemBuildId}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Variant", settings.systemVariant(false), settings.chrootSystemVariant}, {Paint::White, Paint::Green, Paint::Green})
                    View.row(widths, {"Variant ID", settings.systemVariantId(false), settings.chrootSystemVariantId}, {Paint::White, Paint::Green, Paint::Green})
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
