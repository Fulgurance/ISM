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
                alias UI = ISM::Core::Interface

                def start
                    settings = Ism.hostSettings
                    target = settings.targetSettings
                    host = values(settings: settings)
                    remote = settings.targetPath != Default::SystemRoot
                    other = remote ? values(settings: target) : host
                    widths = remote ? View.widths(21, 26, 25) : View.widths(21, 53)

                    View.heading(text: Default::Paths)
                    UI.field(label: Default::TargetPath, value: View.safe(text: settings.targetPath), colour: Paint::Purple, span: 21)
                    UI.field(label: Default::RecoveryPath, value: View.safe(text: settings.recoveryPath), colour: Paint::Purple, span: 21)
                    UI.field(label: Default::Tools, value: View.safe(text: settings.toolsPath), colour: Paint::Purple, span: 21)
                    UI.field(label: Default::Sources, value: View.safe(text: settings.sourcesPath), colour: Paint::Purple, span: 21)

                    puts

                    if remote
                        View.row(widths: widths, values: Default::Columns, colours: {Paint::Green, Paint::White, Paint::White})
                    else
                        View.row(widths: widths, values: Default::Columns.first(2), colours: {Paint::Green, Paint::White})
                    end

                    host.each do |label, value|
                        if Default::Groups.includes?(label)
                            puts
                        end

                        colour = Core::Colour.value(label: label, text: value)

                        if remote
                            requested = other[label]
                            targetColour = Core::Colour.value(label: label, text: requested)

                            View.row(widths: widths, values: {label, value, requested}, colours: {Paint::White, colour, targetColour})
                        else
                            View.row(widths: widths, values: {label, value}, colours: {Paint::White, colour})
                        end
                    end

                    puts
                rescue failure
                    ISM::Error.propagate(failure)
                end

                private def values(*, settings : CommandLine::Settings)
                    {
                        Default::SecurityPolicy => UI.settingText(value: settings.securityPolicy),
                        Default::SecuritySeverity => UI.settingText(value: settings.securitySeverity),
                        Default::DefaultMirror => UI.settingText(value: settings.defaultMirror(forTarget: false)),
                        Default::BuildKernelOptionsAsModule => UI.settingText(value: settings.buildKernelOptionsAsModule(forTarget: false)),
                        Default::AutoBuildKernel => UI.settingText(value: settings.autoBuildKernel(forTarget: false)),
                        Default::AutoDeployServices => UI.settingText(value: settings.autoDeployServices(forTarget: false)),
                        Default::BuildJobs => UI.settingText(value: settings.buildJobs(forTarget: false)),
                        Default::MemoryPerJob => UI.settingText(value: settings.memoryPerJob),
                        Default::Parallelism => UI.settingText(value: settings.parallelism),
                        Default::BuildOptions => UI.settingText(value: settings.buildOptions(forTarget: false)),
                        Default::Architecture => UI.settingText(value: settings.architecture(forTarget: false)),
                        Default::Vendor => UI.settingText(value: settings.vendor(forTarget: false)),
                        Default::OperatingSystem => UI.settingText(value: settings.operatingSystem(forTarget: false)),
                        Default::Abi => UI.settingText(value: settings.abi(forTarget: false)),
                        Default::Triplet => UI.settingText(value: settings.triplet(forTarget: false)),
                        Default::SystemName => UI.settingText(value: settings.systemName(forTarget: false)),
                        Default::SystemFullName => UI.settingText(value: settings.systemFullName(forTarget: false)),
                        Default::SystemId => UI.settingText(value: settings.systemId(forTarget: false)),
                        Default::SystemRelease => UI.settingText(value: settings.systemRelease(forTarget: false)),
                        Default::SystemCodeName => UI.settingText(value: settings.systemCodeName(forTarget: false)),
                        Default::SystemDescription => UI.settingText(value: settings.systemDescription(forTarget: false)),
                        Default::SystemVersion => UI.settingText(value: settings.systemVersion(forTarget: false)),
                        Default::SystemVersionId => UI.settingText(value: settings.systemVersionId(forTarget: false)),
                        Default::SystemAnsiColor => UI.settingText(value: settings.systemAnsiColor(forTarget: false)),
                        Default::SystemCpeName => UI.settingText(value: settings.systemCpeName(forTarget: false)),
                        Default::SystemHomeUrl => UI.settingText(value: settings.systemHomeUrl(forTarget: false)),
                        Default::SystemSupportUrl => UI.settingText(value: settings.systemSupportUrl(forTarget: false)),
                        Default::SystemBugReportUrl => UI.settingText(value: settings.systemBugReportUrl(forTarget: false)),
                        Default::SystemPrivacyPolicyUrl => UI.settingText(value: settings.systemPrivacyPolicyUrl(forTarget: false)),
                        Default::SystemBuildId => UI.settingText(value: settings.systemBuildId(forTarget: false)),
                        Default::SystemVariant => UI.settingText(value: settings.systemVariant(forTarget: false)),
                        Default::SystemVariantId => UI.settingText(value: settings.systemVariantId(forTarget: false)),
                    }
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
