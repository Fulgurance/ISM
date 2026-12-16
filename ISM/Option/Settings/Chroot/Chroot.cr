module ISM

    module Option

        class Settings

            class Chroot < CommandLine::Option

                module Default

                    ShortText = "-ch"
                    LongText = "chroot"
                    Description = "Configure the chroot."
                    Usage = "#{CommandLine::Default::Name} settings chroot [command]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} settings chroot setname \"My Linux\"",
                        "#{CommandLine::Default::Name} settings chroot setmakeoptions -j4"
                    }
                    Options = Array(CommandLine::Option){
                        Chroot::SetSecuritySeverity.new,
                        Chroot::SetSecurityPolicy.new,
                        Chroot::SetDefaultMirror.new,
                        Chroot::EnableBuildKernelOptionsAsModule.new,
                        Chroot::DisableBuildKernelOptionsAsModule.new,
                        Chroot::EnableAutoBuildKernel.new,
                        Chroot::DisableAutoBuildKernel.new,
                        Chroot::EnableAutoDeployServices.new,
                        Chroot::DisableAutoDeployServices.new,
                        Chroot::SetMakeOptions.new,
                        Chroot::SetBuildOptions.new,
                        Chroot::SetTargetArchitecture.new,
                        Chroot::SetTargetVendor.new,
                        Chroot::SetTargetOs.new,
                        Chroot::SetTargetAbi.new,
                        Chroot::SetName.new,
                        Chroot::SetFullName.new,
                        Chroot::SetId.new,
                        Chroot::SetRelease.new,
                        Chroot::SetCodeName.new,
                        Chroot::SetDescription.new,
                        Chroot::SetVersion.new,
                        Chroot::SetVersionId.new,
                        Chroot::SetAnsiColor.new,
                        Chroot::SetCpeName.new,
                        Chroot::SetHomeUrl.new,
                        Chroot::SetSupportUrl.new,
                        Chroot::SetBugReportUrl.new,
                        Chroot::SetPrivacyPolicyUrl.new,
                        Chroot::SetBuildId.new,
                        Chroot::SetVariant.new,
                        Chroot::SetVariantId.new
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
