module ISM
    module KernelConfiguration
        # Carries a resolution problem that the user can explore.
        # Example: a missing symbol keeps the name from the original recipe.
        class ResolutionFailure < ArgumentError

            getter kind : Default::FailureKind
            getter details : Array(String)
            getter unresolvedSymbol : String?
            getter replacementCandidates : Array(String)

            def initialize(@kind : Default::FailureKind, message : String,
                           @details = Array(String).new, @unresolvedSymbol : String? = nil,
                           @replacementCandidates = Array(String).new)
                super(message)
            end

            # Returns true when it is worth trying another valid starting configuration.
            def canRetry? : Bool
                return @kind.unmet_requirements? || @kind.solver_limitation?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
