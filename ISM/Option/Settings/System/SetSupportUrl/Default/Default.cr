module ISM
    module Option
        class Settings
            class System
                class SetSupportUrl
                    module Default
                        Label = "Support URL"

                        ShortText = "-ssu"
                        LongText = "setsupporturl"
                        Description = "Set the support URL for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setsupporturl [supporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setsupporturl https://example.org/support"}

                    end
                end
            end
        end
    end
end
