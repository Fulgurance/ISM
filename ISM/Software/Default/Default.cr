module ISM
    class Software
        module Default

            ServiceMode = 0o755
            KernelOptionYieldInterval = 64

            InvalidAddition = "Invalid or duplicate additional source %s."
            MissingAdditionDirectory = "The archive does not contain the expected source directory %s."
            MakeCaIsolationFailure = "Cannot isolate the staged certificate store."
            MissingCertificateOutput = "Missing or empty staged certificate output %s."
            MakeCaFailure = "Failed to generate the staged certificate store."
            InstallationFilePrefix = ".ism-install-"
            InvalidDefaultSymlinkText = "Expected a canonical installed link path and a nonempty target"
            InvalidDefaultSymlinkSeriesText = "Expected a major or minor version series: %s"
            DefaultSymlinkTargetMustBeStagedText = "Default symlink %s must point to a staged target: %s"
            DefaultSymlinkParentOutsideStagingText = "Default symlink %s has a parent outside the staging directory"
            InvalidInstalledSymlinkPathText = "Expected an absolute installed symlink path: %s"
            InstalledSymlinkReplacementMustBeStagedText = "The declared replacement is not a staged symlink: %s"
            CannotReplaceInstalledSymlinkText = "Cannot replace the installed symlink: %s"
            MajorMinorVersionSeriesFormat = "%d.%d"
            DefaultSymlinkVersionSeriesPattern = /\A(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?\z/

            NetworkSetupFailure = "Could not copy the resolver configuration (%s)."
            ChrootOwnershipRequiresOfflineRoot = "Chroot ownership setup requires an offline target root"
            PythonPipCommandFormat = "%s -m pip %s"

            SourcesArchiveBaseName = "Sources"
            PatchesArchiveBaseName = "Patches"
            MainBuildDirectoryEntry = "MainBuild"
            ArchiveExtensionName = ".tar.xz"
            SourcesArchiveName = "#{SourcesArchiveBaseName}#{ArchiveExtensionName}"
            SourcesDirectoryName = "Sources"
            Retained = ".failed"
            RetainedMessage = "Private debugging files retained at %s"
            Sidecar = ".inventory"
            Handoff = "ISM/workspace/v2"
            Attempt = /\A[0-9a-f]{32}\z/
            UnknownWork = "Unrecognised or altered compilation workspace. Inspect %s before retrying."
            BuildRoot = "Build"
            WorkingRoot = "InSource"
            EntryPattern = /\A[A-Za-z][A-Za-z0-9_+-]{0,63}\z/

        end
    end
end
