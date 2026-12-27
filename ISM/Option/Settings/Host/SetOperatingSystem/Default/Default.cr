module ISM

    module Option

        class Settings

            class Host

                class SetOperatingSystem

                    module Default

                        Label = "Operating system"

                        ShortText = "-so"
                        LongText = "setoperatingsystem"
                        Description = "Set the operating system for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setoperatingsystem [operatingsystem]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setoperatingsystem linux"}

                    end
                end
            end
        end
    end
end
