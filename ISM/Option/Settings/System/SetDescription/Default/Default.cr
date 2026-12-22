module ISM
    module Option
        class Settings
            class System
                class SetDescription
                    module Default
                        Label = "Description"

                        ShortText = "-sd"
                        LongText = "setdescription"
                        Description = "Set the description for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setdescription [description]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setdescription \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
