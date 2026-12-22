module ISM
    module Option
        class Version
            class Switch
                module Default
                    Heading = "ISM version"
                    Previous = "Previous"
                    Requested = "Requested"
                    Switch = "Switch revision"
                    Rebuild = "Rebuild ISM"
                    Revision = "Revision"

                    ShortText = "-sw"
                    LongText = "switch"
                    Description = "Switch to a Git revision and rebuild #{CommandLine::Default::Name}."
                    Usage = "#{CommandLine::Default::Name} version switch [revision]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} version switch master",
                        "#{CommandLine::Default::Name} version switch 8c208f1"
                    }

                end
            end
        end
    end
end
