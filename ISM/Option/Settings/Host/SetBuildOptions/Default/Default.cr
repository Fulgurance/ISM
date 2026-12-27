module ISM

    module Option

        class Settings

            class Host

                class SetBuildOptions

                    module Default

                        Label = "Compiler flags"

                        ShortText = "-sbo"
                        LongText = "setbuildoptions"
                        Description = "Set the compiler flags for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setbuildoptions [flags]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setbuildoptions \"-O2 -march=native -pipe\""}

                    end
                end
            end
        end
    end
end
