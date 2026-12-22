module ISM
    module Option
        class Settings
            class System
                class SetRelease
                    module Default
                        Label = "Release"

                        ShortText = "-sr"
                        LongText = "setrelease"
                        Description = "Set the release for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setrelease [release]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setrelease 1"}

                    end
                end
            end
        end
    end
end
