module ISM

    module Option

        class Settings

            class Target

                class SetBuildOptions

                    module Default

                        Label = "Compiler flags"

                        ShortText = "-sbo"
                        LongText = "setbuildoptions"
                        Description = "Set the compiler flags for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setbuildoptions [flags]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setbuildoptions \"-O2 -march=native -pipe\""}

                    end
                end
            end
        end
    end
end
