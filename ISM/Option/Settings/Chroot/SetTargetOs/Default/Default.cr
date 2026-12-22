module ISM
    module Option
        class Settings
            class Chroot
                class SetTargetOs
                    module Default
                        Label = "Target OS"

                        ShortText = "-sto"
                        LongText = "settargetos"
                        Description = "Set the target operating system for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot settargetos [targetos]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetos linux"}

                    end
                end
            end
        end
    end
end
