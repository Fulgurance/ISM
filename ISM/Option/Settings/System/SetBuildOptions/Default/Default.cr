module ISM
    module Option
        class Settings
            class System
                class SetBuildOptions
                    module Default
                        Label = "Compiler flags"

                        ShortText = "-sbo"
                        LongText = "setbuildoptions"
                        Description = "Set the compiler flags for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setbuildoptions [flags]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setbuildoptions \"-O2 -march=native -pipe\""}

                    end
                end
            end
        end
    end
end
