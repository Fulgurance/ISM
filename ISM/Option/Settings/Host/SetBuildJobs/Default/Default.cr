module ISM

    module Option

        class Settings

            class Host

                class SetBuildJobs

                    module Default

                        Label = "Build jobs"

                        ShortText = "-sbj"
                        LongText = "setbuildjobs"
                        Description = "Set host build jobs to automatic or a positive integer."
                        Usage = "#{CommandLine::Default::Name} settings host setbuildjobs automatic|N"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setbuildjobs 8"}

                    end
                end
            end
        end
    end
end
