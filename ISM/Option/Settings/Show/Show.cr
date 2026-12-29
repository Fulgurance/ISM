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
                    settings = Ism.hostSettings
                    target = settings.targetSettings
                    View.heading(text: Core::Interface::Default::HostSettings)
                    View.field(label: Default::TargetPath, value: settings.targetPath, colour: Paint::Green)
                    View.field(label: Default::Tools, value: settings.toolsPath, colour: Paint::Green)
                    View.field(label: Default::Sources, value: settings.sourcesPath, colour: Paint::Green)
                    showSettings(settings: settings)

                    unless settings.targetPath == Default::SystemRoot
                        View.heading(text: Core::Interface::Default::TargetSettings)
                        showSettings(settings: target)
                    end

                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def showSettings(*, settings : CommandLine::Settings)
                    View.field(label: Default::SecurityPolicy, value: settings.securityPolicy, colour: Paint::Amber)
                    View.field(label: Default::SecuritySeverity, value: settings.securitySeverity, colour: Paint::Amber)
                    View.field(label: Default::DefaultMirror, value: settings.defaultMirror(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::BuildKernelOptionsAsModule, value: Core::Interface.settingText(value: settings.buildKernelOptionsAsModule(forTarget: false)), colour: Paint::Green)
                    View.field(label: Default::AutoBuildKernel, value: Core::Interface.settingText(value: settings.autoBuildKernel(forTarget: false)), colour: Paint::Green)
                    View.field(label: Default::AutoDeployServices, value: Core::Interface.settingText(value: settings.autoDeployServices(forTarget: false)), colour: Paint::Green)
                    View.field(label: Default::BuildJobs, value: settings.buildJobs(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::MemoryPerJob, value: settings.memoryPerJob, colour: Paint::Green)
                    View.field(label: Default::Parallelism, value: settings.parallelism, colour: Paint::Green)
                    View.field(label: Default::BuildOptions, value: settings.buildOptions(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::Architecture, value: settings.architecture(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::Vendor, value: settings.vendor(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::OperatingSystem, value: settings.operatingSystem(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::Abi, value: settings.abi(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::Triplet, value: settings.triplet(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemName, value: settings.systemName(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemFullName, value: settings.systemFullName(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemId, value: settings.systemId(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemRelease, value: settings.systemRelease(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemCodeName, value: settings.systemCodeName(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemDescription, value: settings.systemDescription(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemVersion, value: settings.systemVersion(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemVersionId, value: settings.systemVersionId(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemAnsiColor, value: settings.systemAnsiColor(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemCpeName, value: settings.systemCpeName(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemHomeUrl, value: settings.systemHomeUrl(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemSupportUrl, value: settings.systemSupportUrl(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemBugReportUrl, value: settings.systemBugReportUrl(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemPrivacyPolicyUrl, value: settings.systemPrivacyPolicyUrl(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemBuildId, value: settings.systemBuildId(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemVariant, value: settings.systemVariant(forTarget: false), colour: Paint::Green)
                    View.field(label: Default::SystemVariantId, value: settings.systemVariantId(forTarget: false), colour: Paint::Green)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
