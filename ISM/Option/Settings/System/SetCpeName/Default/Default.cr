module ISM
    module Option
        class Settings
            class System
                class SetCpeName
                    module Default
                        Label = "CPE name"

                        ShortText = "-scpe"
                        LongText = "setcpename"
                        Description = "Set the CPE name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setcpename [cpename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setcpename cpe:/o:example:mylinux:1.0"}

                    end
                end
            end
        end
    end
end
