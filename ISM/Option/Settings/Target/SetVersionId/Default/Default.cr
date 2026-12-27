module ISM

    module Option

        class Settings

            class Target

                class SetVersionId

                    module Default

                        Label = "Version ID"

                        ShortText = "-svi"
                        LongText = "setversionid"
                        Description = "Set the version ID for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setversionid [versionid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setversionid 1.0"}

                    end
                end
            end
        end
    end
end
