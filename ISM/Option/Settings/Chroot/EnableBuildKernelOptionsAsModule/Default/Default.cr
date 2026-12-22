module ISM
    module Option
        class Settings
            class Chroot
                class EnableBuildKernelOptionsAsModule
                    module Default
                        Label = "Kernel modules"

                        ShortText = "-ebkoam"
                        LongText = "enablebuildkerneloptionsasmodule"
                        Description = "Enable the preference for loadable modules for the chroot. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings chroot enablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot enablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
