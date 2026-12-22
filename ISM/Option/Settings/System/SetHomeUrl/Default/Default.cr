module ISM
    module Option
        class Settings
            class System
                class SetHomeUrl
                    module Default
                        Label = "Home URL"

                        ShortText = "-shu"
                        LongText = "sethomeurl"
                        Description = "Set the home URL for the system."
                        Usage = "#{CommandLine::Default::Name} settings system sethomeurl [homeurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system sethomeurl https://example.org"}

                    end
                end
            end
        end
    end
end
