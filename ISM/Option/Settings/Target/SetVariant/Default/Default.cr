module ISM

    module Option

        class Settings

            class Target

                class SetVariant

                    module Default

                        Label = "Variant"

                        ShortText = "-sva"
                        LongText = "setvariant"
                        Description = "Set the variant for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setvariant [variant]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setvariant Desktop"}

                    end
                end
            end
        end
    end
end
