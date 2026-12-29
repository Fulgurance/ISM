module ISM

    module Option

        class Settings

            class Target

                module Default

                    ShortText = "-t"
                    LongText = "target"
                    Description = "Configure the target."
                    Usage = "#{CommandLine::Default::Name} settings target [command]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} settings target setname \"My Linux\"",
                        "#{CommandLine::Default::Name} settings target setbuildjobs 4"
                    }
                    Options = Array(CommandLine::Option){
                        Target::SetSecuritySeverity.new,
                        Target::SetSecurityPolicy.new,
                        Target::SetDefaultMirror.new,
                        Target::EnableBuildKernelOptionsAsModule.new,
                        Target::DisableBuildKernelOptionsAsModule.new,
                        Target::EnableAutoBuildKernel.new,
                        Target::DisableAutoBuildKernel.new,
                        Target::EnableAutoDeployServices.new,
                        Target::DisableAutoDeployServices.new,
                        Target::SetBuildJobs.new,
                        Target::SetParallelism.new,
                        Target::SetMemoryPerJob.new,
                        Target::SetBuildOptions.new,
                        Target::SetArchitecture.new,
                        Target::SetVendor.new,
                        Target::SetOperatingSystem.new,
                        Target::SetAbi.new,
                        Target::SetName.new,
                        Target::SetFullName.new,
                        Target::SetId.new,
                        Target::SetRelease.new,
                        Target::SetCodeName.new,
                        Target::SetDescription.new,
                        Target::SetVersion.new,
                        Target::SetVersionId.new,
                        Target::SetAnsiColor.new,
                        Target::SetCpeName.new,
                        Target::SetHomeUrl.new,
                        Target::SetSupportUrl.new,
                        Target::SetBugReportUrl.new,
                        Target::SetPrivacyPolicyUrl.new,
                        Target::SetBuildId.new,
                        Target::SetVariant.new,
                        Target::SetVariantId.new
                    }

                end
            end
        end
    end
end
