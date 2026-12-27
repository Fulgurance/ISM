module ISM

    module Option

        class Settings

            class Host

                class SetHomeUrl

                    module Default

                        Label = "Home URL"

                        ShortText = "-shu"
                        LongText = "sethomeurl"
                        Description = "Set the home URL for the host."
                        Usage = "#{CommandLine::Default::Name} settings host sethomeurl [homeurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host sethomeurl https://example.org"}

                    end
                end
            end
        end
    end
end
