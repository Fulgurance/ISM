module ISM

    module Option

        class Settings

            class Host

                class SetRelease

                    module Default

                        Label = "Release"

                        ShortText = "-sr"
                        LongText = "setrelease"
                        Description = "Set the release for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setrelease [release]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setrelease 1"}

                    end
                end
            end
        end
    end
end
