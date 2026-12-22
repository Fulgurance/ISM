module ISM
    module Option
        class Settings
            class System
                class SetTargetAbi
                    module Default
                        Label = "Target ABI"

                        ShortText = "-sta"
                        LongText = "settargetabi"
                        Description = "Set the target ABI for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetabi [targetabi]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetabi gnu"}

                    end
                end
            end
        end
    end
end
