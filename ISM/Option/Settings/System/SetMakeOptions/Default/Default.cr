module ISM
    module Option
        class Settings
            class System
                class SetMakeOptions
                    module Default
                        Label = "Make options"

                        ShortText = "-smo"
                        LongText = "setmakeoptions"
                        Description = "Set parallel make jobs for the system. Use -j followed by the job count."
                        Usage = "#{CommandLine::Default::Name} settings system setmakeoptions [-jN]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setmakeoptions -j8"}

                    end
                end
            end
        end
    end
end
