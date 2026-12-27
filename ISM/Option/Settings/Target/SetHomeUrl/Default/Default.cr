module ISM

    module Option

        class Settings

            class Target

                class SetHomeUrl

                    module Default

                        Label = "Home URL"

                        ShortText = "-shu"
                        LongText = "sethomeurl"
                        Description = "Set the home URL for the target."
                        Usage = "#{CommandLine::Default::Name} settings target sethomeurl [homeurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target sethomeurl https://example.org"}

                    end
                end
            end
        end
    end
end
