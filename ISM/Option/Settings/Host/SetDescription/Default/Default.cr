module ISM

    module Option

        class Settings

            class Host

                class SetDescription

                    module Default

                        Label = "Description"

                        ShortText = "-sd"
                        LongText = "setdescription"
                        Description = "Set the description for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setdescription [description]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setdescription \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
