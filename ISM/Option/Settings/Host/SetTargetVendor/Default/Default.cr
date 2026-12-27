module ISM

    module Option

        class Settings

            class Host

                class SetTargetVendor

                    module Default

                        Label = "Target vendor"

                        ShortText = "-stv"
                        LongText = "settargetvendor"
                        Description = "Set the vendor for the host."
                        Usage = "#{CommandLine::Default::Name} settings host settargetvendor [targetvendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host settargetvendor pc"}

                    end
                end
            end
        end
    end
end
