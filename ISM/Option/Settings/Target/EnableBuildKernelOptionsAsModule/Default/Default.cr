module ISM

    module Option

        class Settings

            class Target

                class EnableBuildKernelOptionsAsModule

                    module Default

                        Label = "Kernel modules"

                        ShortText = "-ebkoam"
                        LongText = "enablebuildkerneloptionsasmodule"
                        Description = "Enable the preference for loadable modules for the target. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings target enablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target enablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
