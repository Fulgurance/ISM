module ISM

    module Option

        class Settings

            class Host

                class EnableBuildKernelOptionsAsModule

                    module Default

                        Label = "Kernel modules"

                        ShortText = "-ebkoam"
                        LongText = "enablebuildkerneloptionsasmodule"
                        Description = "Enable the preference for loadable modules for the host. Explicit requirements take priority."
                        Usage = "#{CommandLine::Default::Name} settings host enablebuildkerneloptionsasmodule"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host enablebuildkerneloptionsasmodule"}

                    end
                end
            end
        end
    end
end
