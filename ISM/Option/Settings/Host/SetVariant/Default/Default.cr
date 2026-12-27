module ISM

    module Option

        class Settings

            class Host

                class SetVariant

                    module Default

                        Label = "Variant"

                        ShortText = "-sva"
                        LongText = "setvariant"
                        Description = "Set the variant for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setvariant [variant]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setvariant Desktop"}

                    end
                end
            end
        end
    end
end
