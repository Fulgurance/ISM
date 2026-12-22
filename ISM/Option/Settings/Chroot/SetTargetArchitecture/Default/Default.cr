module ISM
    module Option
        class Settings
            class Chroot
                class SetTargetArchitecture
                    module Default
                        Label = "Target architecture"

                        ShortText = "-star"
                        LongText = "settargetarchitecture"
                        Description = "Set the target architecture for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot settargetarchitecture [targetarchitecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetarchitecture x86_64"}

                    end
                end
            end
        end
    end
end
