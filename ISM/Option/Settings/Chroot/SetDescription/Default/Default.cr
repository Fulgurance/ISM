module ISM
    module Option
        class Settings
            class Chroot
                class SetDescription
                    module Default
                        Label = "Description"

                        ShortText = "-sd"
                        LongText = "setdescription"
                        Description = "Set the description for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setdescription [description]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setdescription \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
