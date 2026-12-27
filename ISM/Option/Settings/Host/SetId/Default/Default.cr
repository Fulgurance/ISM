module ISM

    module Option

        class Settings

            class Host

                class SetId

                    module Default

                        Label = "ID"

                        ShortText = "-si"
                        LongText = "setid"
                        Description = "Set the ID for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setid [id]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setid mylinux"}

                    end
                end
            end
        end
    end
end
