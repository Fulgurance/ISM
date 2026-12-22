module ISM
    module Option
        class Settings
            class System
                class EnableBuildKernelOptionsAsModule
                    module Default
                        Label = "Kernel modules"

                        ShortText = "-ebkoam"
                        LongText = "enablebuildkerneloptionsasmodule"
                        Description = "Enable the preference for loadable modules for the system. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings system enablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system enablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
