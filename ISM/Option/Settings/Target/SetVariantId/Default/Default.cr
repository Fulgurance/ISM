module ISM

    module Option

        class Settings

            class Target

                class SetVariantId

                    module Default

                        Label = "Variant ID"

                        ShortText = "-svai"
                        LongText = "setvariantid"
                        Description = "Set the variant ID for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setvariantid [variantid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setvariantid desktop"}

                    end
                end
            end
        end
    end
end
