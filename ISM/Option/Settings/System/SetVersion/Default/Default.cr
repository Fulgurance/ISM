module ISM
    module Option
        class Settings
            class System
                class SetVersion
                    module Default
                        Label = "Version"

                        ShortText = "-sv"
                        LongText = "setversion"
                        Description = "Set the version for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setversion [version]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setversion 1.0"}

                    end
                end
            end
        end
    end
end
