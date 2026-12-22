module ISM
    class Software
        module Default

            ServiceMode = 0o755
            KernelOptionYieldInterval = 64

            InvalidAddition = "Invalid or duplicate additional source %s."
            UnverifiedAddition = "Verify the additional sources before extraction."
            MissingAdditionDirectory = "The archive does not contain the expected source directory %s."
            AdditionName = /\A[A-Za-z0-9_+.-]+\z/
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
            PythonCommandFormat = "%s %s"
            PythonPipCommandFormat = "%s -m pip %s"




            CouldNotLoadTheAcceptedSourcePublicKeyText = "Could not load the accepted source public key"
            DownloadFailedText = "Download failed"
            CouldNotDownloadReasonText = "Could not download %s%s. Reason: %s"
            ExpectedAnHttpOrHttpsDownloadUrlText = "Expected an HTTP or HTTPS download URL"
            DownloadFailedAfterAttemptsText = "Download failed after %s attempts: %s"
            DownloadRetryNotice = "\r\u001b[2KDownload attempt %s/%s failed: %s. Retrying in %s seconds."
            DownloadRedirectLoopAtText = "Download redirect loop at %s"
            DownloadExceededRedirectsText = "Download exceeded %s redirects"
            TlsCertificateVerificationFailedAtText = "TLS certificate verification failed at %s: %s"
            TlsErrorAtText = "TLS error at %s: %s"
            NetworkErrorAtText = "Network error at %s: %s"
            HttpAtSentNoRedirectLocationText = "HTTP %s at %s sent no redirect location"
            IncompleteResponseFromReceivedOfBytesText = "Incomplete response from %s: received %s of %s bytes"
            CannotWriteText = "Cannot write %s: %s"
            SizeUnknownText = "size unknown"
            ChecksumVerificationFailedText = "Checksum verification failed"
            Sha512ChecksumMismatchForThisFileText = "SHA-512 checksum mismatch for this file."
            InvalidSha512ChecksumFileText = "Invalid SHA-512 checksum file: %s"
            SignatureVerificationFailedText = "Signature verification failed"
            TheChecksumSignatureCouldNotBeVerifiedWithText = "The checksum signature could not be verified with the public key."

            SourcesArchiveBaseName = "Sources"
            SourcesPublicKeyBaseFileName = "PublicKey"
            PatchesArchiveBaseName = "Patches"
            MainBuildDirectoryEntry = "MainBuild"
            PublicKeyExtensionName = ".cert"
            ArchiveExtensionName = ".tar.xz"
            ArchiveSha512ExtensionName = "#{ArchiveExtensionName}.sha512"
            ArchiveSignatureExtensionName = "#{ArchiveExtensionName}.sig"
            SourcesArchiveName = "#{SourcesArchiveBaseName}#{ArchiveExtensionName}"
            SourcesSha512ArchiveName = "#{SourcesArchiveBaseName}#{ArchiveSha512ExtensionName}"
            SourcesSignatureArchiveName = "#{SourcesArchiveBaseName}#{ArchiveSignatureExtensionName}"
            SourcesPublicKeyFileName = "#{SourcesPublicKeyBaseFileName}#{PublicKeyExtensionName}"
            SourcesDirectoryName = "Sources/"
            DownloadAttempts = 3
            DownloadRedirectLimit = 8
            DownloadConnectTimeout = 10.seconds
            DownloadReadTimeout = 20.seconds
            DownloadRetryDelayLimit = 10
            DownloadRedirectStatuses = {HTTP::Status::MOVED_PERMANENTLY,
                                        HTTP::Status::FOUND,
                                        HTTP::Status::SEE_OTHER,
                                        HTTP::Status::TEMPORARY_REDIRECT,
                                        HTTP::Status::PERMANENT_REDIRECT}
            DownloadRetryStatuses = {HTTP::Status::REQUEST_TIMEOUT,
                                     HTTP::Status::TOO_MANY_REQUESTS,
                                     HTTP::Status::INTERNAL_SERVER_ERROR,
                                     HTTP::Status::BAD_GATEWAY,
                                     HTTP::Status::SERVICE_UNAVAILABLE,
                                     HTTP::Status::GATEWAY_TIMEOUT}

        end
    end
end
