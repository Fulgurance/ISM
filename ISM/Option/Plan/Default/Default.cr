module ISM
    module Option
        class Plan
            module Default
                Heading = "System plan"
                Short              = "-pl"
                Name               = "plan"
                Description        = "Review and apply changes to your system."
                Usage              = "ism plan [command]"
                ShowUsage          = "ism plan show"
                ResolveUsage       = "ism plan resolve"
                ShowShort          = "-s"
                ShowName           = "show"
                ShowDescription    = "Compare selected and applied components."
                ResolveShort       = "-r"
                ResolveName        = "resolve"
                ResolveDescription = "Apply the selected configuration."
                UpdateShort        = "-u"
                UpdateName         = "update"
                UpdateDescription  = "Apply changes and update installed software."
                UpdateUsage        = "ism plan update"
            end
        end
    end
end
