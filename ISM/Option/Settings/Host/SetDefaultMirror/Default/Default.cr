module ISM

    module Option

        class Settings

            class Host

                class SetDefaultMirror

                    module Default

                        Label = "Default mirror"

                        ShortText = "-sdm"
                        LongText = "setdefaultmirror"
                        Description = "Set the mirror name for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setdefaultmirror [mirror]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setdefaultmirror Uk"}

                    end
                end
            end
        end
    end
end
