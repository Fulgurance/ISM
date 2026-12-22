module ISM
    module Option
        class Settings
            class System
                class SetTargetOs
                    module Default
                        Label = "Target OS"

                        ShortText = "-sto"
                        LongText = "settargetos"
                        Description = "Set the target operating system for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetos [targetos]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetos linux"}

                    end
                end
            end
        end
    end
end
