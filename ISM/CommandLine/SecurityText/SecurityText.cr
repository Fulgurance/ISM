module ISM
    class CommandLine
        module SecurityText

            Policy = "Policy"
            Threshold = "     Minimum severity   "
            Advisory = "Advisory"
            Severity = "Severity"
            ScoreLabel = "     CVS Score   "
            Date = "Published"
            Issue = "Issue"
            Fix = "Fixed in"
            Parent = "Required by"
            Reference = "Reference"
            RequiredPatches = "Patches"
            Warning = "Security vulnerabilities detected"
            Refused = "Installation blocked by the security policy. No software was installed."
            Question = "Proceed despite the listed vulnerabilities?"
            Accepted = "    Permission applies only to this installation plan."
            Missing = "No advisory catalogue available"
            Empty = "No applicable advisory declared"
            Vulnerable = "Vulnerable"
            ReviewReason = "Reason"
            ReviewLabel = "Status"
            Review = "Correction requires verification"
            Planned = "Source verification pending"
            Patched = "Verified patch recorded"
            Details = "    %s    Severity: %s    Status: %s"
            IdentifierWidth = 14
            SeverityWidth = 8
            SeverityCount = "    %s: %d"
            Summary = "%d installed versions checked, %d affected, %d unresolved advisories, %d corrected, %d without a catalogue."
            Published = "    Published: %s"
            Patches = "    Required patches: %s"
            Source = "    Reference: %s"
            Fixed = "    Corrected releases: %s"
            Score = "    CVS Score: %s"

            AmbiguousAddition = "Multiple sources match %s. Specify the port and version."
            AdditionRefused = "The security policy blocked the additional source %s."
            Unknown = "No software matches %s."
            Cause = "    %s"


        end
    end
end
