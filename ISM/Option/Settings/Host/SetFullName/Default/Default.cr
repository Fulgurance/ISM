module ISM

    module Option

        class Settings

            class Host

                class SetFullName

                    module Default

                        Label = "Full name"

                        ShortText = "-sfn"
                        LongText = "setfullname"
                        Description = "Set the full name for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setfullname [fullname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setfullname \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
