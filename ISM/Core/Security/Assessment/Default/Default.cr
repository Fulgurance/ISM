module ISM
    module Core
        module Security
            class Assessment
                module Default

                    TrustFile = "AdvisoryTrust.inf"
                    TrustError = "Missing, expired or changed advisory catalogue for %s. Review the trusted SHA-512 digest."
                    InvalidPatch = "The applied patch sequence differs from the approved security plan for %s."
                    UnknownScope = "Cannot determine files changed by patch %s"
                    ChangedAgain = "%s also changes %s"
                    Disabled = "disabled"
                    Strict = "strict"
                    Interactive = "interactive"

                end
            end
        end
    end
end
