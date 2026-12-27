module ISM

    module Option

        class Settings

            class Host

                class SetCodeName

                    module Default

                        Label = "Code name"

                        ShortText = "-scn"
                        LongText = "setcodename"
                        Description = "Set the code name for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setcodename [codename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setcodename Aurora"}

                    end
                end
            end
        end
    end
end
