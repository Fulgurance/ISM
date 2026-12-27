module ISM

    module Option

        class Settings

            class Target

                class SetDefaultMirror

                    module Default

                        Label = "Default mirror"

                        ShortText = "-sdm"
                        LongText = "setdefaultmirror"
                        Description = "Set the mirror name for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setdefaultmirror [mirror]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setdefaultmirror Uk"}

                    end
                end
            end
        end
    end
end
