module ISM

    module Core

        module Security

            module Default

                CheckWhetherTheUidAndGidBitsAreText = "Check whether the uid and gid bits are set."
                FailedToSetPermissionsOnText = "Failed to set permissions %s on %s"
                CouldNotChangeSystemAccessText = "Could not change system access"
                ExecutionFailureTitle = "Execution failure"

                Id = 250
                AdminId = 251
                AdminGroup = "ism-admin"
                ServiceShell = "/usr/bin/false"
                ServiceShells = [ServiceShell, "/usr/sbin/nologin", "/sbin/nologin"]
                ServiceHome = "/var/lib/ism"
                LockedPassword = "!"
                UnsafeService = "The ISM service requires a locked password, a private group and a non-interactive shell."
                GroupFile = "/etc/group"
                SetNoNewPrivileges = 38
                ProtectedDirectories = {"usr/lib64", "usr/bin", "usr/sbin", "usr/libexec"}
                AttributeCommand = "/usr/bin/chattr"
                AttributeBatchBytes = 32768
                UnsupportedAttribute = /\Achattr: (?:Operation not supported|Inappropriate ioctl for device|Function not implemented) while (?:reading|setting) flags on (.+)\z/
                ProtectionUnavailable = "Immutable attributes are unavailable for %s."
                ProtectionFailed = "Could not change immutable attributes for %s. %s"
                MissingProtectionTargets = "No eligible system directories were found."
                UnsafeSystemDirectory = "Refusing to follow a symbolic link at %s."

            end
        end
    end
end
