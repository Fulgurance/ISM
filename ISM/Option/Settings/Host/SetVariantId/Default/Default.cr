module ISM

    module Option

        class Settings

            class Host

                class SetVariantId

                    module Default

                        Label = "Variant ID"

                        ShortText = "-svai"
                        LongText = "setvariantid"
                        Description = "Set the variant ID for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setvariantid [variantid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setvariantid desktop"}

                    end
                end
            end
        end
    end
end
