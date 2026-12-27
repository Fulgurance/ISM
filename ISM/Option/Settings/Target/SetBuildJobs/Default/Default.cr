module ISM

    module Option

        class Settings

            class Target

                class SetBuildJobs

                    module Default

                        Label = "Build jobs"

                        ShortText = "-sbj"
                        LongText = "setbuildjobs"
                        Description = "Set parallel build jobs for the target. Use a positive integer."
                        Usage = "#{CommandLine::Default::Name} settings target setbuildjobs N"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setbuildjobs 8"}

                    end
                end
            end
        end
    end
end
