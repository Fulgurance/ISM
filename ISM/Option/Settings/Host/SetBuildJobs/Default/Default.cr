module ISM

    module Option

        class Settings

            class Host

                class SetBuildJobs

                    module Default

                        Label = "Build jobs"

                        ShortText = "-sbj"
                        LongText = "setbuildjobs"
                        Description = "Set parallel build jobs for the host. Use a positive integer."
                        Usage = "#{CommandLine::Default::Name} settings host setbuildjobs N"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setbuildjobs 8"}

                    end
                end
            end
        end
    end
end
