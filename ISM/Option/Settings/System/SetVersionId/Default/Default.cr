module ISM
    module Option
        class Settings
            class System
                class SetVersionId
                    module Default
                        Label = "Version"

                        ShortText = "-svi"
                        LongText = "setversionid"
                        Description = "Set the version ID for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setversionid [versionid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setversionid 1.0"}

                    end
                end
            end
        end
    end
end
