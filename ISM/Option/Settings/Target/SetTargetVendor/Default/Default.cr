module ISM

    module Option

        class Settings

            class Target

                class SetTargetVendor

                    module Default

                        Label = "Target vendor"

                        ShortText = "-stv"
                        LongText = "settargetvendor"
                        Description = "Set the vendor for the target."
                        Usage = "#{CommandLine::Default::Name} settings target settargetvendor [targetvendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target settargetvendor pc"}

                    end
                end
            end
        end
    end
end
