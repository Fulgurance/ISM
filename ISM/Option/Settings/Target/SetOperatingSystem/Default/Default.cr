module ISM

    module Option

        class Settings

            class Target

                class SetOperatingSystem

                    module Default

                        Label = "Operating system"

                        ShortText = "-so"
                        LongText = "setoperatingsystem"
                        Description = "Set the operating system for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setoperatingsystem [operatingsystem]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setoperatingsystem linux"}

                    end
                end
            end
        end
    end
end
