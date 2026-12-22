module ISM
    module KernelConfiguration
        module Default
            enum FailureKind : UInt8
                Conflict
                MissingSymbol
                AmbiguousMigration
                UnmetRequirements
                SolverLimitation
            end
        end
    end
end
