module ISM

    module Option

        class Settings

            class Target

                class DisableAutoBuildKernel

                    module Default

                        Label = "Kernel rebuilds"

                        ShortText = "-dabk"
                        LongText = "disableautobuildkernel"
                        Description = "Disable automatic kernel rebuilds when software requirements change for the target."
                        Usage = "#{CommandLine::Default::Name} settings target disableautobuildkernel"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target disableautobuildkernel"}

                    end
                end
            end
        end
    end
end
