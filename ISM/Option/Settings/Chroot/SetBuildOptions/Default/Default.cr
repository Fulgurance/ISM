module ISM
    module Option
        class Settings
            class Chroot
                class SetBuildOptions
                    module Default
                        Label = "Compiler flags"

                        ShortText = "-sbo"
                        LongText = "setbuildoptions"
                        Description = "Set the compiler flags for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbuildoptions [flags]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbuildoptions \"-O2 -march=native -pipe\""}

                    end
                end
            end
        end
    end
end
