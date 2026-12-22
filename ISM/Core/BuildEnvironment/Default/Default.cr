module ISM
    module Core
        class BuildEnvironment
            module Default

                Missing = "%s requires %s (%s). No permitted release satisfies all active build requirements."
                Conflict = "%s needs conflicting values for %s from %s and %s."
                Changed = "The build providers for %s changed after dependency calculation. Recalculate the installation."
                Unavailable = "The selected build provider %s is missing, incomplete or inconsistent."
                VerificationFailure = "Build environment verification failed.\n\n    Provider: %s\n    Variable: %s\n    Path: %s\n    Offending entry: %s%s\n    Cause: %s"
                LinkDetails = "\n    Symbolic link: %s -> %s"
                LinkLimit = 40
                TooManyLinks = "Circular link or more than %s symbolic links."
                OutsideRoot = "The symbolic link leads above the target root."
                AbsoluteLink = "An absolute link would use the host filesystem before chroot is available."
                MissingEntry = "The entry is missing or inaccessible. %s"
                InvalidOwner = "Owner UID %s is not trusted. Expected UID 0 or %s."
                Writable = "Mode %04o permits group or other writes. Expected neither (for example, 0755)."
                NotDirectory = "Expected a directory."
                NoTraversal = "Cannot traverse directory with mode %04o. Expected search permission."
                NotExecutable = "Expected a regular executable file."
                NoExecution = "Cannot execute file with mode %04o. Expected execute permission."
                MissingRecord = "The provider has no installed record for this executable."
                MissingChecksum = "The installed record has no checksum for this executable."
                ChangedFile = "The executable differs from the provider's recorded SHA-512 checksum."
                ChangedLink = "The symbolic link differs from the provider's recorded target."
                MissingContents = "The provider has no installed entries under this directory."
                RootDirectory = "A build search directory cannot be the target root."
                LinkChecksum = "symlink-sha512:"
                Phase = "Resolving build environments"
                Unresolved = "Cannot resolve the required build variable %s. Check the active dependencies and build settings."
                InvalidExecutable = "Build variable %s must identify an executable by its absolute path."
                Ambiguous = "Select a version for %s. This build has multiple providers."

            end
        end
    end
end
