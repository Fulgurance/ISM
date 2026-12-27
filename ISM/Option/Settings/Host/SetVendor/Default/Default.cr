module ISM

    module Option

        class Settings

            class Host

                class SetVendor

                    module Default

                        Label = "Vendor"

                        ShortText = "-sve"
                        LongText = "setvendor"
                        Description = "Set the vendor for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setvendor [vendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setvendor pc"}

                    end
                end
            end
        end
    end
end
