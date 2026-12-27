module ISM

    module Option

        class Settings

            class Target

                class SetBuildId

                    module Default

                        Label = "Build ID"

                        ShortText = "-sbi"
                        LongText = "setbuildid"
                        Description = "Set the build ID for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setbuildid [buildid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setbuildid 20261215"}

                    end
                end
            end
        end
    end
end
