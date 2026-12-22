module ISM
    module Option
        class Settings
            class System
                class SetId
                    module Default
                        Label = "ID"

                        ShortText = "-si"
                        LongText = "setid"
                        Description = "Set the ID for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setid [id]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setid mylinux"}

                    end
                end
            end
        end
    end
end
