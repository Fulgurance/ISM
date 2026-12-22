module ISM
    class Software
        class SecurityMetadata
            class MountGuard
                module Default
                    Fstab = "etc/fstab"
                    MountInfo = "/proc/self/mountinfo"
                    AllowOwnershipSweep = "x-ism.manage"
                    ProtectMount = "x-ism.ignore"
                    EscapedCharacter = /\x5c([0-7]{3})/
                    InvalidMountTable = "Invalid Linux mount table"
                    SkippedSweepMount = "Skipping baseline ownership on mount %s"
                    UnexpectedMount = "Skipping permissions on mount %s"
                    ProtectedDestination = "Installation destination is on an unexpected or protected mount: %s"
                end
            end
        end
    end
end
