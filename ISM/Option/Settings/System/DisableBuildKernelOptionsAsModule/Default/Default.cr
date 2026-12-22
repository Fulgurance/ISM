module ISM
    module Option
        class Settings
            class System
                class DisableBuildKernelOptionsAsModule
                    module Default
                        Label = "Kernel modules"

                        ShortText = "-dbkoam"
                        LongText = "disablebuildkerneloptionsasmodule"
                        Description = "Disable the preference for loadable modules for the system. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings system disablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system disablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
