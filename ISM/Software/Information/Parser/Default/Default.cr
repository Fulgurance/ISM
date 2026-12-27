module ISM
    class Software
        class Information
            module Parser
                module Default

                    RepeatedBuild = "%s:%d Repeated build dependencies."
                    InvalidFingerprint = "Invalid build provider fingerprint in %s"
                    ProviderDigest = /\A[0-9a-f]{128}\z/
                    UnexpectedRetiredSoname = "Unexpected retired SONAME"
                    RetiredSonameField = "retiredSoname: "
                    UnexpectedDistributedChecksum = "Unexpected distributed configuration checksum"

                    InvalidInitialSectionMessage = "Line %s\nFile: %s\nInvalid section: %s\nThe file must begin with a valid section heading."
                    InvalidNameMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared name contains an invalid character."
                    InvalidVersionMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared version contains an invalid character."
                    InvalidArchitectureListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared architecture list contains an invalid character or is incorrectly formatted."
                    InvalidDescriptionMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared description contains an invalid character."
                    InvalidWebsiteMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared website contains an invalid character."
                    InvalidDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared dependency list contains an invalid character or is incorrectly formatted."
                    InvalidKernelDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared kernel dependency list contains an invalid character or is incorrectly formatted."
                    InvalidKernelDependencyMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared kernel dependency contains an invalid character or is incorrectly formatted."
                    InvalidOptionListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared option list contains an invalid character or is incorrectly formatted."
                    MissingPass = "Missing installationPass for %s in %s"
                    InvalidUniqueDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared unique dependency list contains an invalid character, references an invalid dependency, or is incorrectly formatted."

                    InvalidSelectedDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared selected dependency list contains an invalid character, references an unknown dependency, or is incorrectly formatted."
                    InvalidAllowedCodependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared allowed codependency list contains an invalid character or is incorrectly formatted."

                end
            end
        end
    end
end
