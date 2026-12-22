module ISM
    module Option
        class Settings
            class System
                class SetCodeName
                    module Default
                        Label = "Code name"

                        ShortText = "-scn"
                        LongText = "setcodename"
                        Description = "Set the code name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setcodename [codename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setcodename Aurora"}

                    end
                end
            end
        end
    end
end
