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
                        Settings::SetDefaultMirror.new,
                        Settings::EnableBuildKernelOptionsAsModule.new,
                        Settings::DisableBuildKernelOptionsAsModule.new,
                        Settings::EnableAutoBuildKernel.new,
                        Settings::DisableAutoBuildKernel.new,
                        Settings::EnableAutoDeployServices.new,
                        Settings::DisableAutoDeployServices.new,
                        Settings::SetMakeOptions.new,
                        Settings::SetBuildOptions.new,
                        Settings::SetSystemTargetArchitecture.new,
                        Settings::SetSystemTargetVendor.new,
                        Settings::SetSystemTargetOs.new,
                        Settings::SetSystemTargetAbi.new,
                        Settings::SetSystemName.new,
                        Settings::SetSystemFullName.new,
                        Settings::SetSystemId.new,
                        Settings::SetSystemRelease.new,
                        Settings::SetSystemCodeName.new,
                        Settings::SetSystemDescription.new,
                        Settings::SetSystemVersion.new,
                        Settings::SetSystemVersionId.new,
                        Settings::SetSystemAnsiColor.new,
                        Settings::SetSystemCpeName.new,
                        Settings::SetSystemHomeUrl.new,
                        Settings::SetSystemSupportUrl.new,
                        Settings::SetSystemBugReportUrl.new,
                        Settings::SetSystemPrivacyPolicyUrl.new,
                        Settings::SetSystemBuildId.new,
                        Settings::SetSystemVariant.new,
                        Settings::SetSystemVariantId.new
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
