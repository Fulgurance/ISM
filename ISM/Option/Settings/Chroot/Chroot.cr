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
                        Settings::SetChrootDefaultMirror.new,
                        Settings::EnableChrootBuildKernelOptionsAsModule.new,
                        Settings::DisableChrootBuildKernelOptionsAsModule.new,
                        Settings::EnableChrootAutoBuildKernel.new,
                        Settings::DisableChrootAutoBuildKernel.new,
                        Settings::EnableChrootAutoDeployServices.new,
                        Settings::DisableChrootAutoDeployServices.new,
                        Settings::SetChrootMakeOptions.new,
                        Settings::SetChrootBuildOptions.new,
                        Settings::SetChrootSystemTargetArchitecture.new,
                        Settings::SetChrootSystemTargetVendor.new,
                        Settings::SetChrootSystemTargetOs.new,
                        Settings::SetChrootSystemTargetAbi.new,
                        Settings::SetChrootSystemName.new,
                        Settings::SetChrootSystemFullName.new,
                        Settings::SetChrootSystemId.new,
                        Settings::SetChrootSystemRelease.new,
                        Settings::SetChrootSystemCodeName.new,
                        Settings::SetChrootSystemDescription.new,
                        Settings::SetChrootSystemVersion.new,
                        Settings::SetChrootSystemVersionId.new,
                        Settings::SetChrootSystemAnsiColor.new,
                        Settings::SetChrootSystemCpeName.new,
                        Settings::SetChrootSystemHomeUrl.new,
                        Settings::SetChrootSystemSupportUrl.new,
                        Settings::SetChrootSystemBugReportUrl.new,
                        Settings::SetChrootSystemPrivacyPolicyUrl.new,
                        Settings::SetChrootSystemBuildId.new,
                        Settings::SetChrootSystemVariant.new,
                        Settings::SetChrootSystemVariantId.new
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
