module ISM

    module Option

        class Settings

            class Host

                module Default

                    ShortText = "-h"
                    LongText = "host"
                    Description = "Configure the host."
                    Usage = "#{CommandLine::Default::Name} settings host [command]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} settings host setname MyLinux",
                        "#{CommandLine::Default::Name} settings host setbuildjobs 8"
                    }
                    Options = Array(CommandLine::Option){
                        Host::SetSecuritySeverity.new,
                        Host::SetSecurityPolicy.new,
                        Host::SetDefaultMirror.new,
                        Host::EnableBuildKernelOptionsAsModule.new,
                        Host::DisableBuildKernelOptionsAsModule.new,
                        Host::EnableAutoBuildKernel.new,
                        Host::DisableAutoBuildKernel.new,
                        Host::EnableAutoDeployServices.new,
                        Host::DisableAutoDeployServices.new,
                        Host::SetBuildJobs.new,
                        Host::SetParallelism.new,
                        Host::SetMemoryPerJob.new,
                        Host::SetBuildOptions.new,
                        Host::SetArchitecture.new,
                        Host::SetVendor.new,
                        Host::SetOperatingSystem.new,
                        Host::SetAbi.new,
                        Host::SetName.new,
                        Host::SetFullName.new,
                        Host::SetId.new,
                        Host::SetRelease.new,
                        Host::SetCodeName.new,
                        Host::SetDescription.new,
                        Host::SetVersion.new,
                        Host::SetVersionId.new,
                        Host::SetAnsiColor.new,
                        Host::SetCpeName.new,
                        Host::SetHomeUrl.new,
                        Host::SetSupportUrl.new,
                        Host::SetBugReportUrl.new,
                        Host::SetPrivacyPolicyUrl.new,
                        Host::SetBuildId.new,
                        Host::SetVariant.new,
                        Host::SetVariantId.new
                    }

                end
            end
        end
    end
end
