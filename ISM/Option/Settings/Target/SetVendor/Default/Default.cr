module ISM

    module Option

        class Settings

            class Target

                class SetVendor

                    module Default

                        Label = "Vendor"

                        ShortText = "-sve"
                        LongText = "setvendor"
                        Description = "Set the vendor for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setvendor [vendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setvendor pc"}

                    end
                end
            end
        end
    end
end
