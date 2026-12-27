module ISM

    module Option

        class Settings

            class Host

                class SetName

                    module Default

                        Label = "Name"

                        ShortText = "-sn"
                        LongText = "setname"
                        Description = "Set the name for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setname [name]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setname MyLinux"}

                    end
                end
            end
        end
    end
end
