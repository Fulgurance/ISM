module ISM
    module Option
        class Software
            class Rebuild
                module Default
                    RebuildTitle = "Rebuild software"
                    UsageLabel = "Usage"
                    ShortcutLabel = "Shortcut"
                    ExampleLabel = "Example"
                    RebuildShort       = "-r"
                    RebuildName        = "rebuild"
                    RebuildDescription = "Rebuild installed software without changing explicit requests."
                    RebuildUsage       = "ism software rebuild [name] ..."
                    RebuildExample     = "ism software rebuild Firefox"
                end
            end
        end
    end
end
