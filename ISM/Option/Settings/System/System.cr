module ISM

    module Option

        class Settings

            class System < CommandLine::Option

                module Default

                    ShortText = "-sy"
                    LongText = "system"
                    Description = "Configure the system."
                    Usage = "#{CommandLine::Default::Name} settings system [command]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} settings system setname MyLinux",
                        "#{CommandLine::Default::Name} settings system setmakeoptions -j8"
                    }
                    Options = Array(CommandLine::Option){
                        System::SetSecuritySeverity.new,
                        System::SetSecurityPolicy.new,
                        System::SetDefaultMirror.new,
                        System::EnableBuildKernelOptionsAsModule.new,
                        System::DisableBuildKernelOptionsAsModule.new,
                        System::EnableAutoBuildKernel.new,
                        System::DisableAutoBuildKernel.new,
                        System::EnableAutoDeployServices.new,
                        System::DisableAutoDeployServices.new,
                        System::SetMakeOptions.new,
                        System::SetBuildOptions.new,
                        System::SetTargetArchitecture.new,
                        System::SetTargetVendor.new,
                        System::SetTargetOs.new,
                        System::SetTargetAbi.new,
                        System::SetName.new,
                        System::SetFullName.new,
                        System::SetId.new,
                        System::SetRelease.new,
                        System::SetCodeName.new,
                        System::SetDescription.new,
                        System::SetVersion.new,
                        System::SetVersionId.new,
                        System::SetAnsiColor.new,
                        System::SetCpeName.new,
                        System::SetHomeUrl.new,
                        System::SetSupportUrl.new,
                        System::SetBugReportUrl.new,
                        System::SetPrivacyPolicyUrl.new,
                        System::SetBuildId.new,
                        System::SetVariant.new,
                        System::SetVariantId.new
                    }

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

            end

        end

    end

end
