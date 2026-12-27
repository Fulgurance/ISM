module ISM

    module Option

        class Settings

            class Target

                class SetDescription

                    module Default

                        Label = "Description"

                        ShortText = "-sd"
                        LongText = "setdescription"
                        Description = "Set the description for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setdescription [description]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setdescription \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
