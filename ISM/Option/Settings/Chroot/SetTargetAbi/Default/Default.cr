module ISM
    module Option
        class Settings
            class Chroot
                class SetTargetAbi
                    module Default
                        Label = "Target ABI"

                        ShortText = "-sta"
                        LongText = "settargetabi"
                        Description = "Set the target ABI for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot settargetabi [targetabi]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot settargetabi gnu"}

                    end
                end
            end
        end
    end
end
