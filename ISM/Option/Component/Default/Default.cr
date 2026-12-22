module ISM
    module Option
        class Component
            module Default
                Kind = "Component"
                Short = "-c"
                Name = "component"
                Description = "Inspect and configure the components of your system."
                Usage = "ism component [name] [action]"
                Show = "show"
                ShowShort = "-s"
                ShowDescription = "View current selections."
                ShowUsage = "ism component [name] show"
                ListExample = "ism component show"
                ShowExample = "ism component Architecture show"
                Select = "select"
                SelectShort = "-sel"
                Search = "search"
                SearchShort = "-se"
                SearchDescription = "Find languages or timezones"
                SearchUsage = "ism component [name] search [query]"
                SearchExample = "ism component Language search english"
                Heading = "Components"
                SelectDescription = "Choose a provider or default."
                SelectUsage = "ism component [name] select [value]"
                SelectExample = "ism component Architecture select X86"
                Activate = "activate"
                ActivateShort = "-a"
                ActivateDescription = "Enable an additional choice."
                ActivateUsage = "ism component [name] activate [value]"
                ActivateExample = "ism component FileSystem activate Btrfs-Progs"
                Deactivate = "deactivate"
                DeactivateShort = "-d"
                DeactivateDescription = "Disable a choice."
                DeactivateUsage = "ism component [name] deactivate [value]"
                DeactivateExample = "ism component FileSystem deactivate Btrfs-Progs"
            end
        end
    end
end
