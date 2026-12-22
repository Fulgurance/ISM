module ISM
    module Option
        class Settings
            class System
                class SetName
                    module Default
                        Label = "Name"

                        ShortText = "-sn"
                        LongText = "setname"
                        Description = "Set the name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setname [name]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setname MyLinux"}

                    end
                end
            end
        end
    end
end
