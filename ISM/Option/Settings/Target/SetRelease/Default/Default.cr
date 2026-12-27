module ISM

    module Option

        class Settings

            class Target

                class SetRelease

                    module Default

                        Label = "Release"

                        ShortText = "-sr"
                        LongText = "setrelease"
                        Description = "Set the release for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setrelease [release]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setrelease 1"}

                    end
                end
            end
        end
    end
end
