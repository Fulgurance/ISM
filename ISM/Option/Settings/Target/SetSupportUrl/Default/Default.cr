module ISM

    module Option

        class Settings

            class Target

                class SetSupportUrl

                    module Default

                        Label = "Support URL"

                        ShortText = "-ssu"
                        LongText = "setsupporturl"
                        Description = "Set the support URL for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setsupporturl [supporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setsupporturl https://example.org/support"}

                    end
                end
            end
        end
    end
end
