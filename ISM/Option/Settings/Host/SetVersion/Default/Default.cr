module ISM

    module Option

        class Settings

            class Host

                class SetVersion

                    module Default

                        Label = "Version"

                        ShortText = "-sv"
                        LongText = "setversion"
                        Description = "Set the version for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setversion [version]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setversion 1.0"}

                    end
                end
            end
        end
    end
end
