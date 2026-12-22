module ISM
    module Option
        class Settings
            class System
                class SetFullName
                    module Default
                        Label = "Full name"

                        ShortText = "-sfn"
                        LongText = "setfullname"
                        Description = "Set the full name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setfullname [fullname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setfullname \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
