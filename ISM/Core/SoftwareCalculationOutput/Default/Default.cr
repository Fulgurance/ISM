module ISM
    module Core
        class SoftwareCalculationOutput
            module Default

                Title = "  Software dependency resolution: "
                PhaseLabel = "    Phase".ljust(20)
                Requested = "    Requested".ljust(20)
                SoftwareLabel = "    Current".ljust(20)
                StatsWidth = 36
                CheckedLabel = "%s checked: "
                PendingLabel = "Pending dependency requests: "
                PlanLabel = "%s in the plan: "
                TreesLabel = "Dependency trees remaining: "
                TreesBuiltLabel = "Dependency trees complete: "
                SecurityPhase = "Checking security requirements"
                DetectedLabel = "Vulnerabilities detected: "
                CorrectedLabel = "Corrections planned: "
                Discovering = "Discovering dependencies"
                Checking = "Checking installed options and conflicts"
                Libraries = "Checking shared library dependencies"
                Building = "Building dependency trees"
                Ordering = "Checking and ordering the installation plan"
                PassFormat = " (%s)"
                NoSoftware = "None"
                YieldInterval = 50.milliseconds

            end
        end
    end
end
