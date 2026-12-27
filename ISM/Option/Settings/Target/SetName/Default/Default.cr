module ISM

    module Option

        class Settings

            class Target

                class SetName

                    module Default

                        Label = "Name"

                        ShortText = "-sn"
                        LongText = "setname"
                        Description = "Set the name for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setname [name]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setname MyLinux"}

                    end
                end
            end
        end
    end
end
