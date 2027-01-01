module ISM
    module Option
        class Software
            class Rebuild
                module Default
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
