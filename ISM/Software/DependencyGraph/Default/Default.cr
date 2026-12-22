module ISM
    class Software
        class DependencyGraph
            module Default

                Filename = "DependencyGraph.inf"
                Header = "FORMATVERSION\n    2\nBRANCHES\n"
                PreviousHeader = "FORMATVERSION\n    1\nINFORMATIONCHECKSUM\n    "
                Limit = 1024 * 1024
                Budget = 32 * Limit
                TooLarge = "The graph exceeds the supported size."
                SourceChanged = "Information.inf changed during generation. Run the command again."
                InvalidDestination = "Choose a new output file or an existing dependency graph."
                Progress = "Calculating dependencies ... "
                Status = "%s  |  %d versions, %d branches  |  %ds"

            end
        end
    end
end
