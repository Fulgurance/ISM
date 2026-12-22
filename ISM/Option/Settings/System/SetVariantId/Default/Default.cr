module ISM
    module Option
        class Settings
            class System
                class SetVariantId
                    module Default
                        Label = "Variant ID"

                        ShortText = "-svai"
                        LongText = "setvariantid"
                        Description = "Set the variant ID for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setvariantid [variantid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setvariantid desktop"}

                    end
                end
            end
        end
    end
end
