module ISM

    module Option

        class Settings

            class Target

                class SetVersion

                    module Default

                        Label = "Version"

                        ShortText = "-sv"
                        LongText = "setversion"
                        Description = "Set the version for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setversion [version]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setversion 1.0"}

                    end
                end
            end
        end
    end
end
