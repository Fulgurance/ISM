module ISM

    module Option

        class Settings

            class Host

                class DisableBuildKernelOptionsAsModule

                    module Default

                        Label = "Kernel modules"

                        ShortText = "-dbkoam"
                        LongText = "disablebuildkerneloptionsasmodule"
                        Description = "Disable the preference for loadable modules for the host. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings host disablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host disablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
