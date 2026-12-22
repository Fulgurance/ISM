module ISM
    class PatchInformation
        module Default

            AdvisoryField = "CVES"
            AdvisoryMissing = "Unknown vulnerability"
            AdvisoryMismatch = "Software version outside affected range"
            AdvisoryRepeated = "Duplicate vulnerability identifier"
            AdvisoryDetails = "Software    %s\nPatch       %s\nAdvisory    %s"
            AdvisoryAction = "Run ism software %s showvulnerabilities"
            Fields = %w(ID REFERENCEURL AUTHOR DATE TITLE DESCRIPTION CATEGORY UPSTREAMSTATUS CHECKSUM CVES ORDER STRIPLEVEL ARCHITECTURES OPTIONS EXCLUDEDOPTIONS REQUIREDPATCHES)
            Identifier = /\A[A-Za-z0-9][A-Za-z0-9.+_-]*\z/
            DigestPattern = /\A[0-9a-fA-F]{128}\z/
            UnsafeText = /[[:cntrl:]]/
            Invalid = "Invalid patch descriptor %s"
            InvalidPath = "Expected a regular file at %s"
            InvalidPair = "Missing matching .patch or .inf file in %s"
            Mismatch = "SHA-512 mismatch for %s"
            Duplicate = "Duplicate patch ID %s"
            Missing = "Patch %s requires unavailable patch %s"
            Cycle = "Circular patch dependencies prevent applying %s"
            Unknown = "Unknown"
            Local = "local"
            Port = "port"
            Directory = "Patches"

            DiffHeader = /\A(?:---|\+\+\+) ([A-Za-z0-9_.+@\/-]+)(?:\t.*)?\z/
            UnsupportedDiff = /\A(?:\*\*\* |Index: |GIT binary patch|rename (?:from|to) |copy (?:from|to) |[0-9]+(?:,[0-9]+)?[acd][0-9])/
            OldHeader = "--- "
            NewHeader = "+++ "
            EmptySide = "/dev/null"
            Separator = '/'
            Parent = ".."
            Current = "."

            InvalidName = "Invalid patch path component %s"
            Failed = "Could not apply patch %s"
            NotFound = "Local patch not found at %s"
            Unsupported = "No source patch phase is available for %s"
            NoSourceTypes = %w(VirtualSoftware SemiVirtualSoftware KernelSoftware PythonPackageSoftware)
            PatchExtension = ".patch"
            DescriptorExtension = ".inf"

        end
    end
end
