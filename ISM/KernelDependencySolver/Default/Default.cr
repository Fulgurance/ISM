module ISM
    module KernelDependencySolver
        module Default

            UnresolvedScalar = "UNRESOLVED_SCALAR"
            UnresolvedScalarReference = "<unresolved scalar>"
            EmptyConditionText = "Empty condition"
            InvalidConditionText = "Invalid condition: %s"
            UnexpectedParenthesisText = "Unexpected parenthesis"
            UnbalancedParenthesesText = "Unbalanced parentheses"
            UnterminatedStringText = "Unterminated string"
            InvalidTristateValueText = "Invalid tristate value: %s"
            ExpectedABooleanOrTristateSymbolText = "Expected a Boolean or tristate symbol: %s"
            UnsupportedKconfigComparisonText = "Unsupported Kconfig comparison: %s"
            BuildPreferenceMustBeModuleOrYesText = "Build preference must be Module or Yes"
            DuplicateFeatureInCatalogText = "Duplicate feature in catalog"
            InvalidFeatureNameText = "Invalid feature name: %s"
            ModulesMustBeBooleanText = "MODULES must be Boolean"
            UnknownRequestedFeatureText = "Unknown requested feature: %s"
            UnknownDependenciesForText = "Unknown dependencies for %s: %s"

        end
    end
end
