module ISM

    module Option

        class Settings

            class Target

                class SetFullName

                    module Default

                        Label = "Full name"

                        ShortText = "-sfn"
                        LongText = "setfullname"
                        Description = "Set the full name for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setfullname [fullname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setfullname \"My Linux Distribution\""}

                    end
                end
            end
        end
    end
end
