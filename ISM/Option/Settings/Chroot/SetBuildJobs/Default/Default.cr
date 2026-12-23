module ISM
    module Option
        class Settings
            class Chroot
                class SetBuildJobs
                    module Default
                        Label = "Build jobs"

                        ShortText = "-sbj"
                        LongText = "setbuildjobs"
                        Description = "Set parallel build jobs for the chroot. Use a positive integer."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbuildjobs N"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbuildjobs 8"}

                    end
                end
            end
        end
    end
end
