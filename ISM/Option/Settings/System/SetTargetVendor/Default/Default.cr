module ISM
    module Option
        class Settings
            class System
                class SetTargetVendor
                    module Default
                        Label = "Target vendor"

                        ShortText = "-stv"
                        LongText = "settargetvendor"
                        Description = "Set the target vendor for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetvendor [targetvendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetvendor pc"}

                    end
                end
            end
        end
    end
end
