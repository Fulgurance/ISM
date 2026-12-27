module ISM

    module Option

        class Settings

            class Target

                class SetCpeName

                    module Default

                        Label = "CPE name"

                        ShortText = "-scpe"
                        LongText = "setcpename"
                        Description = "Set the CPE name for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setcpename [cpename]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setcpename cpe:/o:example:mylinux:1.0"}

                    end
                end
            end
        end
    end
end
