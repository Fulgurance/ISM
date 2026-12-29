module ISM

    module Option

        class Settings

            class Target

                class SetMemoryPerJob

                    module Default

                        Label = "Memory per job"

                        ShortText = "-sm"
                        LongText = "setmemoryperjob"
                        Description = "Set the memory estimate per job. Use MiB, GiB or default."
                        Usage = "#{CommandLine::Default::Name} settings target setmemoryperjob SIZE|default"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setmemoryperjob 1536MiB"}

                    end
                end
            end
        end
    end
end
