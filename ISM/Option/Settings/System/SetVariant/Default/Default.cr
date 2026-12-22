module ISM
    module Option
        class Settings
            class System
                class SetVariant
                    module Default
                        Label = "Variant"

                        ShortText = "-sva"
                        LongText = "setvariant"
                        Description = "Set the variant for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setvariant [variant]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setvariant Desktop"}

                    end
                end
            end
        end
    end
end
