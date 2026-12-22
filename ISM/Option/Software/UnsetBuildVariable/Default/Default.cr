module ISM
    module Option
        class Software
            class UnsetBuildVariable
                module Default
                    Heading = "Build environment"
                    Status = "Inherited"
                    Label = "Variable"

                    ShortText = "-ubv"
                    LongText = "unsetbuildvariable"
                    Description = "Remove one override and inherit the previous value."
                    Usage = "#{CommandLine::Default::Name} software [name] unsetbuildvariable [variable]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python unsetbuildvariable CFLAGS"}

                end
            end
        end
    end
end
