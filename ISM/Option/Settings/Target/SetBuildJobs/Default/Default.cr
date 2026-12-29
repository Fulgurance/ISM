module ISM

    module Option

        class Settings

            class Target

                class SetBuildJobs

                    module Default

                        Label = "Build jobs"

                        ShortText = "-sbj"
                        LongText = "setbuildjobs"
                        Description = "Set target build jobs to automatic or a positive integer."
                        Usage = "#{CommandLine::Default::Name} settings target setbuildjobs automatic|N"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setbuildjobs 8"}

                    end
                end
            end
        end
    end
end
