module ISM
    module Option
        class Component
            module Default
                Kind = "Component"
                Short = "-c"
                Name = "component"
                Description = "Inspect and configure the components of your system."
                Usage = "ism component [name] [action]"
                Setup = "setupall"
                SetupShort = "-sa"
                SetupDescription = "Fill unset components from available defaults."
                SetupUsage = "ism component setupall"
                Show = "show"
                ShowShort = "-s"
                ShowDescription = "View current selections."
                ShowUsage = "ism component [name] show"
                ListExample = "ism component show"
                ShowExample = "ism component Architecture show"
                SetDefault = "setDefault"
                SetDefaultShort = "-sd"
                Search = "search"
                SearchShort = "-se"
                SearchDescription = "Find languages or timezones"
                SearchUsage = "ism component [name] search [query]"
                SearchExample = "ism component Language search english"
                Heading = "Components"
                SetDefaultDescription = "Enable a choice and make it the default."
                SetDefaultUsage = "ism component [name] setDefault [value]"
                SetDefaultExample = "ism component Language setDefault English/UK"
                Enable = "enable"
                EnableShort = "-e"
                EnableDescription = "Enable a choice, replacing a single selection if necessary."
                EnableUsage = "ism component [name] enable [value]"
                EnableExample = "ism component FileSystem enable Btrfs"
                Disable = "disable"
                DisableShort = "-d"
                DisableDescription = "Disable a choice."
                DisableUsage = "ism component [name] disable [value]"
                DisableExample = "ism component FileSystem disable Btrfs"
            end
        end
    end
end
