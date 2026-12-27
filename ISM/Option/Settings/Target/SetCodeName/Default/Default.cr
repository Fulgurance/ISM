module ISM

    module Option

        class Settings

            class Target

                class SetCodeName

                    module Default

                        Label = "Code name"

                        ShortText = "-scn"
                        LongText = "setcodename"
                        Description = "Set the code name for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setcodename [codename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setcodename Aurora"}

                    end
                end
            end
        end
    end
end
