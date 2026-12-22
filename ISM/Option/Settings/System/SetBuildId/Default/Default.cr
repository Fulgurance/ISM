module ISM
    module Option
        class Settings
            class System
                class SetBuildId
                    module Default
                        Label = "Build ID"

                        ShortText = "-sbi"
                        LongText = "setbuildid"
                        Description = "Set the build ID for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setbuildid [buildid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setbuildid 20261215"}

                    end
                end
            end
        end
    end
end
