module ISM
    module Option
        class Settings
            class Show < CommandLine::Option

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
                    View.heading(text: Core::Interface::Default::Setting)
                    View.field(label: Default::Root, value: settings.rootPath, colour: Paint::Green)
                    View.field(label: Default::Tools, value: settings.toolsPath, colour: Paint::Green)
                    View.field(label: Default::Sources, value: settings.sourcesPath, colour: Paint::Green)
                    showSettings(settings: settings)

                    unless settings.rootPath == Default::SystemRoot
                        View.heading(text: Core::Interface::Default::Chroot)
                        showSettings(settings: target)
                    end

                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def showSettings(*, settings : CommandLine::Settings)
                    View.field(label: Default::SecurityPolicy, value: settings.securityPolicy, colour: Paint::Amber)
                    View.field(label: Default::SecuritySeverity, value: settings.securitySeverity, colour: Paint::Amber)
                    View.field(label: Default::DefaultMirror, value: settings.defaultMirror(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::BuildKernelOptionsAsModule, value: Core::Interface.settingText(value: settings.buildKernelOptionsAsModule(relatedToChroot: false)), colour: Paint::Green)
                    View.field(label: Default::AutoBuildKernel, value: Core::Interface.settingText(value: settings.autoBuildKernel(relatedToChroot: false)), colour: Paint::Green)
                    View.field(label: Default::AutoDeployServices, value: Core::Interface.settingText(value: settings.autoDeployServices(relatedToChroot: false)), colour: Paint::Green)
                    View.field(label: Default::MakeOptions, value: settings.makeOptions(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::BuildOptions, value: settings.buildOptions(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemTargetArchitecture, value: settings.systemTargetArchitecture(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemTargetVendor, value: settings.systemTargetVendor(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemTargetOs, value: settings.systemTargetOs(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemTargetAbi, value: settings.systemTargetAbi(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemTarget, value: settings.systemTarget(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemName, value: settings.systemName(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemFullName, value: settings.systemFullName(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemId, value: settings.systemId(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemRelease, value: settings.systemRelease(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemCodeName, value: settings.systemCodeName(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemDescription, value: settings.systemDescription(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemVersion, value: settings.systemVersion(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemVersionId, value: settings.systemVersionId(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemAnsiColor, value: settings.systemAnsiColor(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemCpeName, value: settings.systemCpeName(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemHomeUrl, value: settings.systemHomeUrl(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemSupportUrl, value: settings.systemSupportUrl(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemBugReportUrl, value: settings.systemBugReportUrl(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemPrivacyPolicyUrl, value: settings.systemPrivacyPolicyUrl(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemBuildId, value: settings.systemBuildId(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemVariant, value: settings.systemVariant(relatedToChroot: false), colour: Paint::Green)
                    View.field(label: Default::SystemVariantId, value: settings.systemVariantId(relatedToChroot: false), colour: Paint::Green)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
