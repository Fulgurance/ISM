module ISM
    module Option
        class Settings
            class System
                class SetBuildJobs
                    module Default
                        Label = "Build jobs"

                        ShortText = "-sbj"
                        LongText = "setbuildjobs"
                        Description = "Set parallel build jobs for the system. Use a positive integer."
                        Usage = "#{CommandLine::Default::Name} settings system setbuildjobs N"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setbuildjobs 8"}

                    end
                end
            end
        end
    end
end
