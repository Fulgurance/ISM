module ISM
    module Option
        class Settings
            class System
                class SetDefaultMirror
                    module Default
                        Label = "Default mirror"

                        ShortText = "-sdm"
                        LongText = "setdefaultmirror"
                        Description = "Set the mirror name for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setdefaultmirror [mirror]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setdefaultmirror Uk"}

                    end
                end
            end
        end
    end
end
