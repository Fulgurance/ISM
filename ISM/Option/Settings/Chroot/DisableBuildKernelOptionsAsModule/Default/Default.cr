module ISM
    module Option
        class Settings
            class Chroot
                class DisableBuildKernelOptionsAsModule
                    module Default
                        Label = "Kernel modules"

                        ShortText = "-dbkoam"
                        LongText = "disablebuildkerneloptionsasmodule"
                        Description = "Disable the preference for loadable modules for the chroot. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings chroot disablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot disablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
