module ISM

    module Option

        class Settings

            class Host

                class SetSupportUrl

                    module Default

                        Label = "Support URL"

                        ShortText = "-ssu"
                        LongText = "setsupporturl"
                        Description = "Set the support URL for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setsupporturl [supporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setsupporturl https://example.org/support"}

                    end
                end
            end
        end
    end
end
