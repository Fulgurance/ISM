module ISM

    module Option

        class Settings

            class Target

                class SetId

                    module Default

                        Label = "ID"

                        ShortText = "-si"
                        LongText = "setid"
                        Description = "Set the ID for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setid [id]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setid mylinux"}

                    end
                end
            end
        end
    end
end
