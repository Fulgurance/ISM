module ISM
    class Software
        class Versions
            module Default
                Filename = "Versions.inf"
                Policy = "MULTIPLEVERSIONS"
                Single = "Single"
                Family = "Family"
                Full = "Full"
                Header = "VERSIONS"
                Name = "    name: "
                Releases = "    releases:"
                Item = "        "
                Identifier = /\A[A-Za-z0-9](?:[A-Za-z0-9_.+-]*[A-Za-z0-9_+-])?\z/
                Selector = /\A\[([A-Za-z0-9][\w.+-]*)\]/
                Bound = /\A(>=|<=|>|<|=)?([A-Za-z0-9][\w.+-]*)\z/
                Range = " ~ "
                Any = ">=0.0.0"
                Invalid = "Invalid version history in %s"
                Changed = "Published version order, family or coexistence policy changed in %s"
                Missing = "Unknown release %s in %s"
                UnknownFamily = "Unknown version family %s in %s"
                InvalidRange = "Invalid version constraint %s in %s"
                Duplicate = "Ambiguous version identity %s in %s"
                MaxLength = 200
            end
        end
    end
end
