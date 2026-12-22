module ISM
    module Option
        class Software
            class SetBuildVariable
                module Default
                    Heading = "Build environment"
                    Status = "Local preference"
                    Label = ""

                    ShortText = "-sbv"
                    LongText = "setbuildvariable"
                    Description = "Set a build variable for this software or version."
                    Usage = "#{CommandLine::Default::Name} software [name] setbuildvariable [variable] [value]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python setbuildvariable CFLAGS \"-O2 -pipe\""}

                end
            end
        end
    end
end
