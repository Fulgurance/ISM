module ISM
    class Port
        module Default
            SecureRemote = "Remote port repositories require HTTPS"
            GitRestrictions = %w(-c protocol.allow=never -c http.sslVerify=true -c http.followRedirects=false -c protocol.http.allow=never -c protocol.ssh.allow=never -c protocol.git.allow=never -c protocol.file.allow=never -c protocol.https.allow=never)

            PortNamePattern = /\A[A-Za-z0-9][A-Za-z0-9._-]*\z/
            OpeningDirectoryPrefix = ".ism-opening-"
            GitUrlCredentialsPattern = /([A-Za-z][A-Za-z0-9+.-]*:\/\/)[^\s\/'"@]+@/
            GitUrlQueryPattern = /([A-Za-z][A-Za-z0-9+.-]*:\/\/[^\s'"?]+)\?[^\s'"]+/
            GitControlCharacterPattern = /[\x00-\x08\x0B-\x1F\x7F]/

            InvalidPortNameText = "Invalid port name %s."
            PublicKeyDeclined = "A public key was declined."
            PortOpeningRaceMessage = "A port registration or checkout was created while this port was opening."
            FailedToOpenPortReasonText = "Failed to open port @%s. Reason: %s"
            CouldNotCloneMasterText = "could not clone master"
            CouldNotVerifyTheClonedMasterBranchText = "could not verify the cloned master branch"
            MissingClonedMasterBranchMessage = "The cloned port does not have a checked-out master branch."
            CheckoutExistsWithoutAPortRegistrationAtText = "Checkout %s exists without a port registration at %s."
            InvalidRegistrationFileMessage = "The port registration at %s is not a regular file."
            RegistrationNameMismatchMessage = "The name in the registration at %s does not match the requested port."
            RegistrationUrlConflictMessage = "The port name is already registered for a different URL at %s."
            MissingRegisteredCheckoutMessage = "The port is registered, but there is no usable Git checkout at %s."
            ExpectedARegularPublicKeyFileAtText = "Expected a regular public key file at %s"
            CouldNotFetchMasterText = "could not fetch master"
            CouldNotResolveTheFetchedCommitText = "could not resolve the fetched commit"
            CouldNotInitializeTheGitCheckoutText = "could not initialize the Git checkout"
            CouldNotInspectTheWorkingTreeText = "could not inspect the working tree"
            CouldNotCheckOutTheFetchedCommitBecauseText = "Could not check out the fetched commit because the staging checkout contains local changes."
            CouldNotCheckOutTheFetchedCommitText = "could not check out the fetched commit"
            GitFailureDetails = "Git %s. %s"
            DirtySynchronizationCheckoutText = "The working tree contains local changes. The existing checkout was kept."
            GitExitedWithStatusText = "Git exited with status %s."

            LocalPrefix = "[/]"
            RemotePrefix = "@"
            InvalidLocalSource = "The local port source must be outside ISM’s managed software directory: %s"
            InvalidLocalEntry = "Expected a regular file or directory in the local port: %s"
            InvalidLocalRecipe = "Invalid local port recipe at %s: %s"
            MissingLocalRecipes = "No software recipes found in the local port: %s"
            LocalOpeningFailureText = "Failed to open local port "
            LocalPortSourceText = " from "
            LocalFailureReasonText = ". Reason: "
            LocalRefreshRollbackFailure = "Could not restore the previous local port. Its snapshot is still at %s. Reason: %s"
            ChangedLocalRegistration = "The local port registration changed during synchronization."
            LocalRecipeIdentityMismatch = "The port, name, or version in Information.inf does not match its directory."
            MissingLocalInstaller = "Installer.cr is missing or is not a regular file."

        end
    end
end
