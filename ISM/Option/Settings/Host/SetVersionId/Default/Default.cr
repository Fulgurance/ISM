module ISM

    module Option

        class Settings

            class Host

                class SetVersionId

                    module Default

                        Label = "Version"

                        ShortText = "-svi"
                        LongText = "setversionid"
                        Description = "Set the version ID for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setversionid [versionid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setversionid 1.0"}

                    end
                end
            end
        end
    end
end
