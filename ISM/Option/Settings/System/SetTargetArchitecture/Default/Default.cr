module ISM
    module Option
        class Settings
            class System
                class SetTargetArchitecture
                    module Default
                        Label = "Target architecture"

                        ShortText = "-star"
                        LongText = "settargetarchitecture"
                        Description = "Set the target architecture for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetarchitecture [targetarchitecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetarchitecture x86_64"}

                    end
                end
            end
        end
    end
end
