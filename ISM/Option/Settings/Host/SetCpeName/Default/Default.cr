module ISM

    module Option

        class Settings

            class Host

                class SetCpeName

                    module Default

                        Label = "CPE name"

                        ShortText = "-scpe"
                        LongText = "setcpename"
                        Description = "Set the CPE name for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setcpename [cpename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setcpename cpe:/o:example:mylinux:1.0"}

                    end
                end
            end
        end
    end
end
