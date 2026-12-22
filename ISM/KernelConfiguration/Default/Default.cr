module ISM
    module KernelConfiguration
        module Default

            ConflictingKernelRequirementsForConfigAndText = "Conflicting kernel requirements for CONFIG_%s: %s and %s"
            SoftwareNeedsConfigEnabledButRecordedText = "CONFIG_%s must be enabled, but another requirement specifies %s"
            AmbiguousKernelMigration = "CONFIG_%s has no unambiguous transitional replacement for %s%s"
            MissingKernelSymbol = "CONFIG_%s is absent from the selected kernel for %s%s"
            SavedKernelOptionText = "saved kernel option"
            KernelRequirementOriginSuffix = " (required by %s)"
            InvalidRecipeKernelRequirementText = "Invalid kernel dependency: %s"
            KernelRequirementTypeMismatchText = "CONFIG_%s cannot be set to %s with its declared Kconfig type"
            KernelRequirementOwnerFormat = "%s [%s]"
            InvalidKernelSymbolText = "Invalid kernel symbol: %s"
            InvalidStringValueForText = "Invalid string value for %s"
            InvalidKernelSettingForText = "Invalid kernel setting %s for %s"
            KernelSymbolMustBeEnabled = "CONFIG_%s must be enabled"
            KernelValueMismatch = "CONFIG_%s could not be set to %s"
            KernelSymbolReference = "CONFIG_%s"

        end
    end
end
