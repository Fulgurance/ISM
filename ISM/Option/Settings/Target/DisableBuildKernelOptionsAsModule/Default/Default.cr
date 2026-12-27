module ISM

    module Option

        class Settings

            class Target

                class DisableBuildKernelOptionsAsModule

                    module Default

                        Label = "Kernel modules"

                        ShortText = "-dbkoam"
                        LongText = "disablebuildkerneloptionsasmodule"
                        Description = "Disable the preference for loadable modules for the target. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings target disablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target disablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
