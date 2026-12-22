module ISM
    class CommandLine
        private class CodependencyPlan
            record State, ready : Inventory, steps : Array(Info), score : Score
        end
    end
end
