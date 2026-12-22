module ISM
    module Option
        class Implementation
            module Default
                Kind = "Implementation"
                Heading = "Implementations"
                Short = "-i"
                Name = "implementation"
                Description = "Find the software that supplies a required feature."
                Usage = "ism implementation [name] [action]"
                Show = "show"
                ShowShort = "-s"
                ShowDescription = "List implementations or inspect one."
                ShowUsage = "ism implementation [name] show"
                ListExample = "ism implementation show"
                ShowExample = "ism implementation Argp show"
            end
        end
    end
end
